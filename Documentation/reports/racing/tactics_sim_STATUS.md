# The slalom AI: status

Made by `tools/slalom_status.py` at every commit; do not edit. **19 December 2026, 01:34**

**Now:** Build the slalom start world in the training simulator (the board card is in, provisional), then the Godot side, parity and the first training of the start. Deadline: 18:00 on 18 December.

**Waiting for you:**

- Max: confirm the defaults taken in the night (progress file, session 1)
- Michiel, TQ2: may the physics still change more than speed 30 %, angles 10 degrees, gybe cost half to double?
- Max: the 2 % repeat limit was not met for chop and lake timing numbers; the card is used as measured (default taken on the user's order)
- Max/Michiel: the parity test of behaviour is still red after the gybe card was re-measured at five entry angles (worst gap 27 m, was 59 m; 4 of 9 green): fix the fork board model (plane-up at 18 kt, turn speed loss, heading wander) or accept the 10 m limit as too strict, then train round 3. Brain in the game: 40.3 % on time against 75.3 % for the rule skipper, advice no-go for now

## Tasks

| | Task | Who |
|---|---|---|
| ✅ | Write the spec, exact enough to build from, checked against the game's code | Opus |
| ✅ | Write down the defaults taken in the night, to confirm | Sonnet |
| ✅ | Backlog story, links and checks | Haiku |
| ✅ | Write the board measuring tool (tools/board_card.sh) | Sonnet |
| ✅ | Measure every number twice (flat: good; chop and lake: rough, accepted) | PC |
| ✅ | The current AI's slalom starts, 100 races (about 2 hours) | PC |
| ✅ | Check what each measured number means | Opus |
| ✅ | The start world in the training simulator (session 5) | Opus |
| 🔵 | The game's side: inputs, choices, loading a brain (session 6) | Sonnet |
| ⚪ | Check that both worlds agree (session 7) | Sonnet |
| ⚪ | First training of the start and its test in the game (session 8) | PC |

## Usage

Plan limits: **5-hour window 2% (resets Dec 19, 5:50am), Week 1% (resets Dec 25, 11pm)**

**Last 24 hours**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 113 | 205k | 583k | 23.6M |
| Sonnet 5.5 | 415 | 453k | 2.3M | 84.8M |

**Since 17 December 2026**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 337 | 530k | 1.8M | 76.3M |
| Sonnet 5.5 | 480 | 517k | 2.6M | 94.9M |
| Haiku 5.5 | 15 | 8k | 104k | 640k |

Tokens, from the chats on the PC that made the commit.

## The plan

| | Session | Main work |
|---|---|---|
| ✅ | 1. Spec | Opus xhigh |
| ⚪ | 2. Persona fixed per person | Sonnet |
| ✅ | 3. Fork set-up | Sonnet |
| ✅ | 4. Board card, part 1 | Sonnet |
| ✅ | 5. The start world | Opus xhigh |
| ✅ | 6. Godot side | Sonnet |
| ✅ | 7. Parity for the start | Sonnet |
| 🔵 | 8. Training 1: the slalom start | Sonnet |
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
