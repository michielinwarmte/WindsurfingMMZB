# Round 2, track F: sources of what is drawn

| What is drawn | Physics field | Formula | Where its numbers come from |
|---|---|---|---|
| The head's way up (in the game) | none (the chest's up from the skeleton) | 0.8 of the way from the chest's up to the vertical (`FigureSkeleton._head_up`, `HEAD_UPRIGHT_SHARE`) | the videos: "the head sits level, neck neutral, chin up" (`research/stance_from_videos.md`); round 1 used 0.5. Estimate |
| The ceiling's getter | none | the higher hand over the head's middle, along the water's vertical (`hands_over_eyes_m`) | Winter 2009, figure 4.1: eye line 0.936 H, head's middle 0.933 H |
| Trial only (`seat_from_search`): power share | `Telemetry.tws_at_sail_kt` | smoothstep 13 to 21 kt, eased (omega 3) | estimate: the autopilot's 18 and 24 kt reaches read 15.1 and 20.1 kt at the sail |
| Trial only: trunk wanted | the power share | 32 degrees (light) to 22 (full) in space | the videos' 20 to 27 and 5 to 15 in the picture; the probe reads the picture at about 0.5 to 0.65 of space. Estimate |
| Trial only: the hands over the shoulder line | the power share | 0.8 to 0.9 of the way from the chin to the nose, at most 0.025 m under the eyes | the videos: "between the chin and the nose" |
| Trial only: the shoulders' way out | the hands on the drawn boom, the ankles in the straps, `sim.sailor.position` | the largest out the arms (0.95 of the comfortable reach) and both legs (0.993 and 0.976 of a leg) allow, closed form; the trunk leaned in 8-degree steps (then halved 3 times) until the arms stay at 0.84 of their length or more | the brief's order (ceiling, power, arms, loop) |
| Trial only: the way out from the boom | `sim.sailor.position` and the ankles | 0.6 toward the physics' body, 0.9 toward 0.8 m windward of the feet's middle (`AWAY_BALANCE_SHARE`) | so both legs reach when the boom is aft (24 kt: hands 0.56 m behind the front foot) |
| Trial only: the hard ceiling | the hands on the boom | trunk turned toward upright (3 per s), then the hips up (0.15 m/s) while the legs are within 0.97 of their length | PLAN_ROUND2 rule 6; the paces from round 1's worst moves per tick |
