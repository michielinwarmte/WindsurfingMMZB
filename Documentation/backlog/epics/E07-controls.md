# E07 · The player's controls

Owner: Max and Tarpie for the design and the feel, the lead for the build; Michiel where a control is a new physics input | Roadmap: GP1 to GP12, GD1 to GD7, UI2 | Questions: Q21, Q22, Q23, Q24, Q25

**Goal.** Interactive, learnable and progressable control of the sailor: easy to just go, a little challenging to go fast, fun even on a long straight. A ladder of control from "the autopilot sails and you steer" to "every control is yours", each step a real sailor's skill on real physics, on keyboard and mouse and on a gamepad, taught by lessons.

**Done when (1.0).** The control ladder (Q21) is in the game with its levels named on the HUD; every level is fun on a long straight by the feel checklist (gust reading and easing, the rail and the trim, pumping, chop timing, the wind-shadow duel, speed runs); the gamepad sails every level; the five lessons exist; the gybe's timing and the chop's timing are measured windows; the push's risk is real in every wind (E01.S06).

**Where things stand (6 November 2026).** Two keyboard modes (beginner: A/D steer, W/S push and ease since 6 November, Space with A/D chooses tack or gybe; advanced: raw rake, tilt, weight, sheet), the push dial on the keys and the mouse (wheel and a burst), the body on the mouse as the feet's press (toes and heels, front and back foot), the interactive manoeuvres (the turn follows A/D, the body carves, the flip on a second Space), the recovery reflex, the time trial with splits against your best, gust patches you can read on the water, the fin's hum and the rig's creak, the chatter and the spray. A gamepad works in the menus only. No lessons (the How to sail page is eight static tips, partly stale), no levels or unlocks, no profile, no feedback on technique, no pumping, no chop absorb, no held gybe flip. The seven gameplay decisions GD1 to GD7 are built as settings but not decided; GP3 (tuning by play) was never done. Max on the mouse body, 6 November: "works nice".

## Stories

### E07.S01 · The controls of 6 November checked, and GD1 to GD7 decided
Status: review | Size: S | Owner: Max, Tarpie | Milestone: M1 | Needs: the night3 build | Roadmap: GP2, GP12, GD1 to GD7
Done when: Max has played the push on the mouse, the feet's press, Space with A/D and the interactive manoeuvres and answered the open questions of the four gameplay reports, and GD1 to GD7 have a decision each in the roadmap.
- [ ] T1 The push on the mouse: the wheel's direction, the burst's form, the reading of "push in combination with mouse control" (`gp2_push_on_mouse.md` section 8)
- [ ] T2 The feet's press: the feel, the 100 % back foot that stalls a broad reach (`gp2_feet_pressure.md` section 10)
- [ ] T3 The manoeuvres: a flip without a cue a little late so a good cue pays, the sheet keys as a cue, the gauge's "carving" (`gp_manoeuvres_6nov.md` section 7)
- [ ] T4 GD1 to GD7 decided (the dial's place is W/S now; spring-back; neutral's speed; the modes; the HUD; the mouse's centre and roll)

### E07.S02 · Tuning by play
Status: todo | Size: M | Owner: Max, Tarpie | Milestone: M2 | Needs: E07.S01 | Roadmap: GP3
Done when: the push curve's range and neutral per wind strength, the body's ranges and level, and the manoeuvre windows are tuned with the checklist ("could you just go? did pushing pay? did you see the fall coming? could you find and hold the best rail?") in 12, 18 and 24 kt on flat water and chop.
- [ ] T1 Three play-test rounds with the checklist; the numbers in the configs
- [ ] T2 The reflex's numbers swept (the night run's part B) and the chosen variant played

### E07.S03 · The control ladder
Status: todo | Size: M | Owner: the lead, Max for the names | Milestone: M2 | Needs: Q21, E07.S01 | Roadmap: GP6, GP5
Done when: the levels (a proposal: 1 Autopilot: steer only; 2 Push; 3 Push and body; 4 Manual) are presets of a list of assists (auto-sheet, the balance reflex, the recovery reflex, the automatic flip, the automatic rail), the HUD names the level, the settings show the list for whoever wants to mix, and the AI's hands are untouched.
- [ ] T1 The assists as one list in the settings with the presets
- [ ] T2 The level on the HUD and in the results (a time trial record per level)
- [ ] T3 Advanced mode folded into level 4 (or kept apart: Max)
- [ ] T4 Package B made permanent (GP6): the mouse through `SimControls` fields, not the config copy

### E07.S04 · Sailing on a gamepad
Status: review | Size: M | Owner: the lead | Milestone: M2 | Needs: E07.S03, Q23, Max's play-test with a real pad | Roadmap: GP5, GD1, UI2
Done when: every level sails on a gamepad (the left stick steers, the triggers push and ease, the right stick is the body, the face buttons the manoeuvres and the cue), with dead zones and sensitivity in the settings, rumble at the fin's limit, and the menus already navigable.
- [x] T1 The input map and the controller's reading of sticks and triggers (1 December 2026, `gp/gamepad-1dec`: `windsurfer/gamepad_steer.gd`; Max: "try 5 different steering ways that are more fun than now. use the gamepad intuitively", then "and 3 extra": eight ways were built and tested, Max kept one (T4): the left stick steers as A and D, harder the further it is pushed; RB held with it is the short turn, as Shift ("we need the extra short turn with the stick + a button"; full lock alone is the plain hardest turn); RT gas, LT brake round the push level; the right stick the body; A tack or gybe, Y camera, View reset)
- [x] T2 Dead zones, sensitivity, rumble (the stick's dead zone in Settings > Sailing; each way has its own curve; the rumble is near a fall and at one, not yet at the fin's limit: no spin-out in main)
- [x] T3 The Controls page for the gamepad, the pad's buttons along the bottom when it was used last; no Steam Deck at hand
- [x] T4 Max plays the eight ways with a real pad and keeps one (or two) as the default; the others go or stay as settings (Max, 1 December 2026: "1 is the best" (Carve), and the other seven removed on his word; a copy of the eight-way version is in the worktree's `.sim_output/pad/eight_ways_1dec2026/`, not in git)
- [ ] T5 The bench `tools/pad_check.sh` (the stick against the keyboard, six jobs with the short turn, 12 to 24 kt) after any change to the stick's steering
- [ ] T6 The triggers as the sailor's own arms and body (Max, 1 December 2026: "we need the push to be more skillfull with the triggers ... push wrong and be slower. and push right and be faster", then after three trigger choices (gas and brake, a strength that tires, the feet): "not anything of this. it needs to control more direct things. the feet pressure is wierd. direct weight shift. arm power. sheet in or something"). Built: RT the arms, pulling the sail in as far as it is pressed (let go: the sail out; `PlayerController._sheets_with_the_pad()`, the auto-sheet only in a tack or gybe); LT the body, hanging out from standing (35 % of the reach, an estimate) to the whole reach (`hang_out_share()`, written into the board's own `SailorConfig.lean_max_m` by `WindsurferNode._hang_out_as_the_pad_says()`); the hands hold until 95 % of the reach is used (`pad_ease_hike_share`; the keys' 0.85 cost the bench's skilled player 2 to 3 kt), then the sail slips; the SAIL card (`ui/sail_gauge.gd`): the trim against the most drive (Autopilot.best_alpha_deg), "pull in / right / let out / overpowered", the arms and the hang-out. Measured (`.sim_output/pad/direct_trim`, `direct_hold95`): standing (LT let go) the 18 kt broad reach makes 10.7 kt at best, hung out 23.5; at 24 kt the sail pulled in without hanging out falls 3 to 5 times in 25 s; with the 95 % hold the right trim (RT 0.9) makes 28.1 kt on the 24 kt broad reach (the keys' auto-sheet about 25.7) and the sail pulled fully in 10.4 (stalled), half hung out it falls. Then Max: "okay it works cool. but i want 20% autopilot 80% player instead of 100% player. and the autopilot does do max 20% so the autopilot stuff doesnt help you correcting if going fast": `pad_autopilot_share` 0.2 (Settings > Sailing > Gamepad autopilot) mixes the auto-sheet's own trim into RT, full hang-out into LT, and gives the recovery reflex (its ease, its bear-away, its step forward) only that share; the hands' slip stays in full (the sailor's strength). Measured (`.sim_output/pad/auto20`): the right trim at 24 kt on the broad reach 30.3 kt, fully in 26.9 (was 10.4: softened, still slower), half hung out still falls, RT let go still about 1 kt. Then Max: "hangout does not work. it needs to be weight to the back": LT is now the weight to the back (`PlayerController.weight_back()`: the body's back-foot press, MouseBody.back, so the simulation's own feet put the weight aft and the front foot's pull hangs the body back; 80 % LT, the sailor's own trim 20 %; planing in the straps only); the sideways reach is the sailor's own again (the node no longer writes `lean_max_m`). Measured (`.sim_output/pad/weight_back`, RT 0.9): in 18 kt full weight back +5 % (beam 21.5 -> 22.5, broad 23.9 -> 25.0); in 12 kt the beam reach 12.3 -> 2.4 kt; in 24 kt the beam reach 28.2 -> 3.7 and a fall, the broad reach two falls. No physics changed. Max's play-test pending (the 95 % hold is an estimate to tune by play); the three trigger choices of the evening are kept outside git in `.sim_output/pad/trigger_choices_1dec2026/`

### E07.S05 · The gybe in two presses
Status: todo | Size: M | Owner: the lead, Michiel for PH4 | Milestone: M2 | Needs: E01.S09 T2 | Roadmap: GP8, GP9, PH4
Done when: the gybe is a carve on the first press and a flip on the second, with a window that shrinks with the wind; too early stalls, too late backs and catapults; the tack stays one press; measured at 12, 18 and 24 kt.
- [ ] T1 The held flip (`SimControls.hold_side`) until the second press; the window from GP9's measurement
- [ ] T2 The foot change in the gybe (E08.S03)
- [ ] T3 The reward for a good cue (the hands-off flip a little late: Max's call)

### E07.S06 · Pumping
Status: todo | Size: S | Owner: the lead | Milestone: M3 | Needs: E01.S09 T1 | Roadmap: PH39
Done when: a pump key (or the body's rhythm on the mouse) gets the board onto the plane from a deep course and out of a lull, costs effort, and the AI pumps too.
- [ ] T1 The key and the rhythm; the effort meter (no HUD number: the sailor's breathing in the sound?). What a pump gains by its rate and size, and what it costs: `Documentation/reports/science/pumping.md` (12 Dec 2026)
- [ ] T2 The time trial's start from rest uses it

### E07.S07 · Absorbing chop with timing
Status: todo | Size: M | Owner: the lead | Milestone: M3 | Needs: E01.S07 T3 | Roadmap: GP7, PH5
Done when: a timing press as the nose meets a wave face keeps the board in the water and the fin gripping; bad timing launches the board, the fin loses grip in the air and it lands in a spin-out or a catapult; the rhythm follows the real wave spacing.
- [ ] T1 The knees as the input (PH5) on the press; the window from the wave spacing and the speed
- [ ] T2 Measured on the lake's chop and the sea's at 18 and 24 kt
- [ ] T3 The body on the mouse as the alternative (forward and back in rhythm)

### E07.S08 · Feedback: why you fell
Status: todo | Size: S | Owner: the lead | Milestone: M4 | Needs: — | Roadmap: —
Done when: after a fall a one-line plain-language note says what happened (a catapult in a gust with the sail sheeted in; a spin-out at 30 kt with the back foot pressed; a nose dive after a crest) from the telemetry, and a ten-second replay can be watched.
- [ ] T1 The fall's cause from the fall recorder (`Game/dev/fall_log.gd`)
- [ ] T2 The replay of the last ten seconds (the state ring buffer; the camera free)

### E07.S09 · The lessons
Status: todo | Size: M | Owner: Max for the words, the lead | Milestone: M4 | Needs: E07.S03, E05.S07 | Roadmap: UI2
Done when: five lessons mirror the ladder (1 steer and tack; 2 push and ease for a gust; 3 the rail and the trim; 4 the gybe; 5 pumping and chop), each a two-minute drill with a pass mark and a debrief, given by the coach on the beach and from the pause menu; the How to sail page is rewritten as the reference (UI2).
- [ ] T1 The five drills designed (the condition, the task, the pass mark)
- [ ] T2 Built on the open water spot; the debrief from the telemetry
- [ ] T3 The How to sail and Controls pages and the README's table rewritten for the push and the ladder

### E07.S10 · Speed runs and the record per spot
Status: todo | Size: S | Owner: the lead | Milestone: M7 | Needs: E04.S14 | Roadmap: GP4
Done when: a speed run over 500 m (and the 10-second and 2-second bests, GPS style) is a race type with a record per spot, level and gear, and Lüderitz's canal is its home.
- [ ] T1 The speed run as a race type and its HUD
- [ ] T2 The records in the profile (E13.S04)

### E07.S11 · Progression in the career
Status: todo | Size: S | Owner: the lead | Milestone: M8 | Needs: Q22, E14.S01 | Roadmap: —
Done when: the career unlocks the levels by lessons passed or results (Q22), free sailing stays open, and the HUD shows the next step.
- [ ] T1 The unlock rules
- [ ] T2 The coach's and the office's prompts

### E07.S12 · The player's low-speed control and the push at 100 % (7 November): Max's sign-off, then merged
Status: review | Size: S | Owner: Max, the lead | Milestone: M1 | Needs: — | Roadmap: —
Done when: Max has sailed `WindsurfingMMZB-play-7nov2026-record` (or a later folder) and agrees: 100 % push is full power, the low-speed steering and heel are as on the 6 November evening-keys build, no sheet-off glitches, the mouse body centred at launch; then `physics/realism-7nov` is merged into play and main with the team.
- [x] T1 100 % push is full power on the player's board: the eases give way from 75 % (`push_commit_from`), the lake training's slow sheet-in while getting going out (d8338dc)
- [x] T2 The low-speed control back to 6 November: five of the trainings' numbers out of `NIGHT_TUNING`, the slow head-up only after a start until the player steers (d70cd1e). Proved against the 6 November build: the course wanders 0.5 to 1.3°, 30° key turns keep 31 to 43°, the heel 5 to 9°
- [x] T3 The sheet keys: a stalled sail ends the keys' hold and the auto-sheet eases back to its trim (9e97706, found in Max's own recording)
- [x] T4 The mouse body starts in the middle when the game takes the mouse (1f0966c)
- [ ] T5 Max's sign-off (8 November 00:00: "much much better")
- [ ] T6 Merged with the team: play/6nov-evening, then main
- [ ] T7 The sheet-in (26 Nov, Max: "not sheeted in enough", his drone photo of a sail fully in): the push ladder leaves the sail fully in once planing (50 %: drive_share 1.0, hike_share 1.0; 75 %: hike_share 1.2; 7762f9e on physics/reality-fixes); in gusts and waves at 50 % the boom 31/29/39 -> 15/19/27 deg off the centreline at 12/18/24 kt, 2.4 to 3.2 m/s faster, no falls. Full push sheets in further through the sail's physics (E01.S20 T1). Max's play-test
- [ ] T8 Rake-first steering for the player (the videos: rake about 31 deg, lean 24 to 27 deg; the player's helm holds the rig nearly upright, about 10 deg of lean; the autopilot's Helm.hold_rake_first already leans it 24 deg): waits for the yaw balance (E01.S08 T9), because today's balance holds a straight course at 17 deg of rake
Notes: report `Documentation/reports/physics/realism_audit_7nov2026.md`, the last two sections. Lesson: a tuner with no guard for a behaviour trades it away; the lake suite now guards low-speed steering (E09.S08). The lake training stopped on Max's word, 7 November 23:25 ("it's good now, save it").
