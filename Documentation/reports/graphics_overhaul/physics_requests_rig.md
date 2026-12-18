# Track R (the rig): what the physics would need to offer for a better picture

Wishes only: nothing under `Game/sim/` was changed by this track (PLAN.md, rule 1).

| # | Wish | Why the picture wants it | What the picture does meanwhile |
|---|---|---|---|
| P1 | A public getter on `SailModel` for whether the strip sail is on (for example `func strips_on() -> bool: return _strip_on`) | The picture must know which twist to draw, from state that travels to a LAN puppet; the config is each PC's own copy | `RigFlex.strips_on()` reads the private field `SailModel._strip_on` (read only) |
| P2 | The twist's steady answer for the sail without strips as a physics function (or the strip sail on by default) | Today the picture keeps its own table of the strip sail's steady twist (`SailTwistTable`), which must be made again when the strip sail's numbers change (a test catches a stale table) | `Game/dev/make_sail_twist_table.gd` makes the table; `test_the_table_is_the_strip_sails_answer_today` checks one row |
