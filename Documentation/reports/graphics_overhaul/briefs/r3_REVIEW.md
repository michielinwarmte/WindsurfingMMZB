# Round 3: added for the independent reviewer

[REVIEWER.md](REVIEWER.md) and [r2_REVIEW.md](r2_REVIEW.md) hold. The plan is
[PLAN_ROUND3.md](../PLAN_ROUND3.md): section 2 says what Max saw and what was measured, section 3
the rules, section 4 each track's "done when".

**Under review:** the joined game in the lead's folder `WindsurfingMMZB-graphics` at the commit
your launch message names. **"Before" is the build Max played:** `5e1d349`, in
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig` (read only). Round 2's reviewer looked
at that build and then investigated Max's points; its findings, sheets, probes and traces are your
"before" (the lead's folder: `.screenshots/review/joined_r2/REVIEW.md` and `INVESTIGATION.md`,
sheets 01 to 13 there, and `.sim_output/review/joined_r2/` with `clash_probe.gd` and the
`clash_*.txt` traces). Take the same views again; where an old sheet does not show a view you
need, take the "before" picture yourself in the rig folder.

## Rows

1. **The sail through the sailor in the gybe** (Max's first point). Run
   `tools/graphics/clash_probe.gd` (the builder's copy of round 2's reviewer's; read both first to
   see it still measures the same) at 12, 18 and 24 kt on both tacks with the player's keys: the deepest
   clash per body part, before and after. The gate is 3 cm. Then your own sequences at 0.1 s
   steps, close and from high: does anything still pass through the body where the probe's
   capsules do not see it (the shader's belly, the boom's ends)?
2. **The flip against video 01**: the mast near upright while the sail turns; the pace (slow,
   whip, catch); the sail slack while it turns and filling with a snap; the sailor low and
   compact, the free hand. Is it a flip now, or still a revolving door? Does the drawn rig end
   where the physics has it, without a jump at the end of the flip?
3. **The tack**: the same probe and sequences. The builder may not have reached it; say what is
   there.
4. **Weight**: a 24 kt reach with waves and an 18 kt one, at 0.05 s steps from the side and from
   astern through the biggest slam, and a gust's edge: does the mast's top lag and spring back,
   do the head and the leech shake and settle, does the body's weight follow through? Visible at
   the player's camera, or only in close-ups? Too much (rubber) anywhere? Does anything drift or
   keep ringing in steady sailing? And rule 4: the rig's direction, the hands and the hips must be
   where they were.
5. **The arms**: the same ratio as sheet 13 (forearm and upper arm against the face's width), the autopilot
   and the player's board, against the same real frames; the elbow's and the armpit's crease; the
   sleeves at the vest; the hands on the boom; the twelve sailors.
6. **Nothing else got worse**: the reach's stance (it should be unchanged apart from the arms),
   the sail on a reach, the player's camera on open water and on the lake.

For every row: PASS, MINOR or FAIL; better, same or worse than the build Max played; kind (a) or
(b). **For each of the three tracks: keep it, or take it out again.**

## Your report (at most 450 words)

Better than the build Max played: yes, the same, or worse. The table. Keep or take out, per track.
What Max would still say about each of his points. What you could not judge. The sheets' paths.
The full findings in `.screenshots/review/joined_r3/REVIEW.md` in the lead's folder.
