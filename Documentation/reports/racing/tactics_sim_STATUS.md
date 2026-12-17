# The slalom AI: status

Made by `tools/slalom_status.py` at every commit; do not edit. **17 December 2026, 20:29**

**Now:** Night run: write the exact spec (what the AI sees, chooses and is rewarded for), so the training world can be built on it.

## Tasks

| | Task | Who |
|---|---|---|
| 🔵 | Write the spec, exact enough to build from, checked against the game's code | Opus |
| ⚪ | Write down the defaults taken in the night, to confirm | Sonnet |
| ⚪ | Backlog story, links and checks | Haiku |
| ⚪ | Board card tool and the rule skipper's baseline (session 4) | Sonnet |
| ⚪ | The start world in the training simulator (session 5) | Opus |
| ⚪ | The game's side: inputs, choices, loading a brain (session 6) | Sonnet |
| ⚪ | Check that both worlds agree (session 7) | Sonnet |
| ⚪ | First training of the start and its test in the game (session 8) | PC |

## Usage

Plan limits: **5-hour window 37% (resets Dec 17, 11:10pm), Week 33% (resets Dec 18, 11pm)**

**Last 24 hours**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 76 | 118k | 602k | 21.6M |
| Sonnet 5.5 | 14 | 10k | 152k | 758k |
| Haiku 5.5 | 5 | 695 | 29k | 54k |

**Since 17 December 2026**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 76 | 118k | 602k | 21.6M |
| Sonnet 5.5 | 14 | 10k | 152k | 758k |
| Haiku 5.5 | 5 | 695 | 29k | 54k |

Tokens, from the chats on the PC that made the commit.

## The plan

| | Session | Main work |
|---|---|---|
| 🔵 | 1. Spec | Opus xhigh |
| ⚪ | 2. Persona fixed per person | Sonnet |
| ✅ | 3. Fork set-up | Sonnet |
| ⚪ | 4. Board card, part 1 | Sonnet |
| ⚪ | 5. The start world | Opus xhigh |
| ⚪ | 6. Godot side | Sonnet |
| ⚪ | 7. Parity for the start | Sonnet |
| ⚪ | 8. Training 1: the slalom start | Sonnet |
| ⚪ | 9. Robustness gate | Sonnet |
| ⚪ | 10. Slalom generator | Sonnet |
| ⚪ | 11. Board card, part 2 | Sonnet |
| ⚪ | 12. The full world | Opus xhigh |
| ⚪ | 13. Parity for the race | Sonnet |
| ⚪ | 14. Training 2a: the gybe mark | Sonnet |
| ⚪ | 15. Training 2b: a full slalom alone | Sonnet |
| ⚪ | 16. Training 2c: with a fleet | Opus high |
| ⚪ | 17. Mistakes layer | Sonnet |
| ⚪ | 18. Training 3: personas and pressure on | Opus high |
| ⚪ | 19. Believability measures | Sonnet |
| ⚪ | 20. Maintenance | Sonnet |
| ⚪ | 21. Close | Sonnet |

✅ done · 🔵 busy · ⚪ open · ⛔ blocked. Details: [tactics_sim_PROGRESS.md](tactics_sim_PROGRESS.md)
