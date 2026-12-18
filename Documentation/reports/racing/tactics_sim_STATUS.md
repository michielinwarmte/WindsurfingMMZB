# The slalom AI: status

Made by `tools/slalom_status.py` at every commit; do not edit. **18 December 2026, 04:35**

**Now:** Night run: measure the board on today's physics (the board card) and how well the current AI starts, so the training world matches the game.

**Waiting for you:**

- Max: confirm the defaults taken in the night (progress file, session 1)
- Michiel, TQ2: may the physics still change more than speed 30 %, angles 10 degrees, gybe cost half to double?

## Tasks

| | Task | Who |
|---|---|---|
| ✅ | Write the spec, exact enough to build from, checked against the game's code | Opus |
| ✅ | Write down the defaults taken in the night, to confirm | Sonnet |
| ✅ | Backlog story, links and checks | Haiku |
| ✅ | Write the board measuring tool (tools/board_card.sh) | Sonnet |
| 🔵 | Measure every number twice | PC |
| ✅ | The current AI's slalom starts, 100 races (about 2 hours) | PC |
| ✅ | Check what each measured number means | Opus |
| ⚪ | The start world in the training simulator (session 5) | Opus |
| ⚪ | The game's side: inputs, choices, loading a brain (session 6) | Sonnet |
| ⚪ | Check that both worlds agree (session 7) | Sonnet |
| ⚪ | First training of the start and its test in the game (session 8) | PC |

## Usage

Plan limits: **5-hour window 6% (resets Dec 18, 9:20am), Week 40% (resets Dec 18, 11pm)**

**Last 24 hours**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 237 | 341k | 1.3M | 53.5M |
| Sonnet 5.5 | 85 | 77k | 331k | 11.5M |
| Haiku 5.5 | 15 | 8k | 104k | 640k |

**Since 17 December 2026**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 237 | 341k | 1.3M | 53.5M |
| Sonnet 5.5 | 85 | 77k | 331k | 11.5M |
| Haiku 5.5 | 15 | 8k | 104k | 640k |

Tokens, from the chats on the PC that made the commit.

## The plan

| | Session | Main work |
|---|---|---|
| ✅ | 1. Spec | Opus xhigh |
| ⚪ | 2. Persona fixed per person | Sonnet |
| ✅ | 3. Fork set-up | Sonnet |
| 🔵 | 4. Board card, part 1 | Sonnet |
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
