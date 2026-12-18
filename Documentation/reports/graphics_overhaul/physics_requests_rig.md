# Track R (the rig): what the physics would need to offer for a better picture

Wishes only: nothing under `Game/sim/` was changed by this track (PLAN.md, rule 1).

| # | Wish | Why the picture wants it | What the picture does meanwhile |
|---|---|---|---|
| P1 | A public getter on `SailModel` for whether the strip sail is on (for example `func strips_on() -> bool: return _strip_on`) | The picture must know which twist to draw, from state that travels to a LAN puppet; the config is each PC's own copy | `RigFlex.strips_on()` reads the private field `SailModel._strip_on` (read only) |
| P2 | The twist's steady answer for the sail without strips as a physics function (or the strip sail on by default) | Today the picture keeps its own table of the strip sail's steady twist (`SailTwistTable`), which must be made again when the strip sail's numbers change (a test catches a stale table) | `Game/dev/make_sail_twist_table.gd` makes the table; `test_the_table_is_the_strip_sails_answer_today` checks one row |
| P3 | The mast's sideways bend as physics (a beam with its stiffness and its first mode), or at least a measured swing frequency and damping | The picture's spring (2 Hz, damping 0.4) is an estimate from a beam formula; video 07 shows twice the drawn bend at 1.8 m above the boom | The tunnel's law (set + 2.4 mm/Pa) with an estimated spring; the gap is in `notes_rig.md` |
| P4 | The rig's acceleration (or the mast's inertial load) as a field that travels | A landing or a slam should bend the mast by its own inertia, not only through the change of the sail's load | Only the load's change shows |
| P5 | The upper strips' share of the load as a scalar that travels (for example the top third's lift coefficient over the sail's) | The loose leech's slack would come from the top's own load instead of the picture's proxy (head twist less angle of attack) | The proxy, with look thresholds (`RigFlex.LEECH_SLACK_*`) |
