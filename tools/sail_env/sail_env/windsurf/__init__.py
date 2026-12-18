"""The slalom start world (SPEC.md, `slalom-spec-1`): the windsurf board from the game's board card, the start line and
mark 1, the fleet's rules and wind shadows, the 89 inputs, the 8 intents and training 1's reward.

Everything here follows `SPEC.md` in this folder; the section numbers in the comments are SPEC.md's.

    from sail_env.windsurf.start_env import SlalomStartEnv
    env = SlalomStartEnv()                       # reads Game/config/board_card.json and game_numbers.json
    obs, state = env.reset(key)                  # obs: (N_MAX, 89)
    obs, state, reward, done, info = env.step(key, state, intents)    # intents: (N_MAX,) ints 0..7

Angles in this package are DEGREES (as SPEC.md writes them and the board card stores them), not the radians of the
rest of sail-env; only the calls into sail-env's weather convert.
"""

SPEC_VERSION = "slalom-spec-1"
