# The tail fix: sources

Every number the tail fix changed or leaned on, where it comes from and how good it is. "Read" = the text or the
figure was read in this work; the night's own sources are in [../fin_tail/SOURCES.md](../fin_tail/SOURCES.md).

| What | Value | Source | Quality |
|---|---|---|---|
| The measured fin's size | span 37 cm, surface area 300 cm2 ("AR is aspect ratio (Span^2 / Surface Area = 37^2 / 300 = 4.56)") | Sutherland et al., "Fluid-structure interaction analyses of a composite windsurf fin" (the F-Hot 37 cm slalom fin), read from the paper's text: https://leighsutherland.com/wp-content/uploads/2022/09/20.-Fluid-structure-interaction-analyses-of-a-composite-windsurf-fin.pdf_small.pdf | stated in the paper |
| The measured fin's chords | 10 cm at the base, 2.3 cm at the tip, 2 degrees of aft rake | Saldanha 2019 (thesis), as a web search summarised it; not read in full | summary |
| The measured fin's flex | 55.2 N/mm at 40 % of the span, 5.0 N/mm at 80 % (100 N, 20 mm) | Nascimento 2017, as PHYSICS_SPEC.md section 4 records it | measured |
| A bent fin pushes up | "the 2-way FSI predicts an increasingly significant" upward part of the fin's force as it deflects; "Vertical force is important in terms of ... supporting the weight of the board, rig and sailor" | the same paper (read) | FSI, validated on lift in a cavitation tunnel |
| The sail near its stall in more wind | at 16.5 degrees the race-trimmed (low camber) sail's lift falls from about 0.97 to 0.90 between 4 and 8 m/s, at 12.2 degrees from about 0.95 to 0.73: less is lost near the stall | Zhang et al. 2025, Fig. 8a and 8e (`Documentation/Science/2501.13254v1.pdf`, read off the figure) | measured, read off a figure to about 0.03 |
| The stall of the twisted sail | "from around 17 degrees for the twist-free rigid sail model, to 20 degrees for our case" | the same paper (read) | measured |
| A real rider's pull at full power | 0.87 of the body's weight sideways (0.81 to 0.90) | video 07, the body tracker (`Documentation/reports/reality_fixes/PROGRESS.md`) | one camera |
| What the game's rider holds | a total sail force of 1.0 to 1.06 times his weight; beyond it the board heels 10 degrees and more and he falls | `tools/tail_fix/sweep_table.py` on the yardstick's chart runs | the game, measured |
| The wind at the sail | the game's wind at 10 m times (height / 10 m)^0.11: about 0.87 at the sail's centre | `WindConfig.shear_exponent`, `reference_height_m` | the game's own profile |
| Max's gear chart | 90 kg: to 18 kn 44 cm / 80+ cm / 8.0+; 18-22 kn 37-38 cm / 72 cm / 7.5; 20-25 kn 36 cm / 72 cm / 6.7-7.0; 22-27 kn 33-34 cm / 63 cm / 6.7-7.0; 25+ kn 32-33 cm / 62 cm / 5.7 | Max, 27 November 2026 (QUESTIONS.md Q56); taken as winds a forecast or a mast gives (10 m), the lead's reading | the sailor's own practice |
| The front foot's pull | 150 to 250 N held, about 400 N briefly | Max, 30 October 2026 ("correct.") | the sailor's own estimate |
| Slalom speeds against the wind | fully powered on a beam reach about 1.2 to 1.4 times the true wind at 18 to 25 kn (mid-20s kn in 18 to 20, 30 to 32 in 25+) | Seabreeze GPS forum, "How fast is slalom board?" (a web search's summary): https://www.seabreeze.com.au/forums/Windsurfing/Gps/How-fast-is-slalom-board?page=1 | sailors' reports |
