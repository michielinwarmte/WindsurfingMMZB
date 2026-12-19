# Physics requests, round 3 track I (weight)

- The rig has no mass or swing of its own and is welded to the deck in pitch
  (`rig_pitch_with_deck` 1). The picture's whip answers the deck's pitch acceleration; with the
  14 December hold (0.25, Max's open decision) the rig would stand steadier and the whip shrink by
  itself.
- A field for "the board just hit a wave" (a slam: the water support's jump) would let the head and
  the body answer slams rather than every acceleration.
- The sail's force is quasi-steady: no added mass of the sail, no inertial load on the hands.
- Whether `rig.foot_velocity` and `rig.angular_velocity` reach a LAN puppet's sim each snapshot was
  not checked here (the whip reads them).
