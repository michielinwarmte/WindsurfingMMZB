# The slalom AI: status

Made by `tools/slalom_status.py` at every commit; do not edit. **17 December 2026, 20:24**

**Now:** The set-up is finished. Next: session 1, the exact spec, with /slalom or /slalom night.

**Waiting for you:**

- Start it: a new chat in the WindsurfingMMZB folder, then /slalom night
- TQ2: may the physics still change more than speed 30 %, angles 10 degrees, gybe cost half to double?

## Tasks

| | Task | Who |
|---|---|---|
| ✅ | Plan checked and revised, slalom only | Opus |
| ✅ | Python, Godot and the training world installed and tested | Opus |
| ✅ | First board measurements and the current AI's starts | Opus |
| ✅ | The status page and the usage in the commits | Opus |
| ⚪ | Spec: what the AI sees, chooses and is rewarded for | Opus |

## Usage

Plan limits: **5-hour window 33% (resets Dec 17, 11:10pm), Week 32% (resets Dec 18, 11pm)**

**Last 24 hours**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 72 | 116k | 549k | 20.7M |
| Sonnet 5.5 | 7 | 2k | 61k | 238k |
| Haiku 5.5 | 5 | 695 | 29k | 54k |

**Since 17 December 2026**

| Model | Answers | Written | Read new | Read again (cache) |
|---|--:|--:|--:|--:|
| Opus 5.5 | 72 | 116k | 549k | 20.7M |
| Sonnet 5.5 | 7 | 2k | 61k | 238k |
| Haiku 5.5 | 5 | 695 | 29k | 54k |

Tokens, from the chats on the PC that made the commit.

## The plan

| | Session | Main work |
|---|---|---|
| ⚪ | 1. Spec | Opus xhigh |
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
