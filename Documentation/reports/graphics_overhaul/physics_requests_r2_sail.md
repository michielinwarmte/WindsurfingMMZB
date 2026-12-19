# Round 2, track S: physics requests

- The physics swaps the boom to the other side in one tick at a gybe (`SailModel.sail_side`). The picture now takes 0.6 to 1.6 s to show it (S1). A physics rig that swings round the mast over that time, with the sail unpowered meanwhile, would let the picture follow it instead of lagging behind it.
