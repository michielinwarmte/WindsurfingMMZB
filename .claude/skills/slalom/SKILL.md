---
name: slalom
description: Carry on with the slalom AI plan. Finds the next session, does it, and gives each part to the right model by itself.
argument-hint: "[status | night | your answer or wish]"
disable-model-invocation: true
model: claude-sonnet-5-5
effort: high
---

Carry on with the plan in `Documentation/reports/racing/tactics_sim_plan.md`. You are the lead. The person said: $ARGUMENTS

## 1. Find where we are

Read the progress file `Documentation/reports/racing/tactics_sim_PROGRESS.md`. No file: we are at session 1. From the
plan read section 8, and only the sections the present session names. If the person said `status`: tell them in a few lines
what is done, what is next and who is waited on, and stop.

Do one session, the first that is not done. Do not start it while something it waits on is open: an unanswered question of
section 14 that blocks it, a feel stop, or a stop of 9.5 that was not passed. Ask for that instead, as a short
numbered list in plain language with your recommendation. What the person said above may be the answer: write it down
in the progress file first.

**If the person said `night`:** they are asleep and cannot answer. Work by section 6 instead of stopping after one session.

**Keep the person able to see what you do.** They look at a page made from `Documentation/reports/racing/tactics_sim_tasks.json`.
At the start, write in it: `session` (its number), `goal` (one plain sentence: what you are doing and why) and `tasks`: every
step you plan, each with `text` (plain words), `who` (Opus, Sonnet, Haiku or PC) and `state` (`open`, `doing`, `done`,
`blocked`). Change it the moment a step starts or ends, add steps that turn up, put what you need from the person in
`waiting_for`, and add a finished session to `sessions_done`. Commit and push after every finished task, not only at the end:
away from home the person sees only GitHub. The usage is added to the commit by itself; never write it by hand. If
`.sim_output/slalom_status/index.html` is older than a minute, start `python -I tools/slalom_status.py watch` in the
background with the training world's Python (`tools/sail_env.sh` shows where it is).

## 2. Give the work to the right model

The person chooses no models. Section 8.3 says who does what in this session:

| Work | Who |
|---|---|
| The Opus column | the `slalom-thinker` agent; in sessions 1, 5 and 12 ask for effort `xhigh` |
| The Sonnet column | you, here, yourself |
| The Haiku column, and every command with long output | the `slalom-runner` agent |

This command is the person's request to use these two agents. Use no others, and one at a time unless two jobs share no
files. **Always wait for a helper inside the same turn: call it with `run_in_background: false`.** If your turn ends while a
helper works, this chat carries on with its own standard model instead of Sonnet. Helpers start
without this conversation, so give each one: the job, the files and the plan's section to read, and exactly what you want
back. Do not redo their work; check that it answers the question.

Go to `slalom-thinker` without asking the person when: a test is still red after two real attempts, a parity test is red and
the cause is not clear, a training misses its stop, or the spec is silent or contradicts the code.

## 3. Long runs

A command that takes more than about ten minutes: start it yourself in the background with one wake-up (the training method's
`suite_summary.py <run> --wait`), write its name in the progress file, and end your turn. When it is ready, let
`slalom-runner` fill in the table.

## 4. Limits

- Slalom only. Nothing upwind.
- The stop rules of section 13 hold. Never change `Game/sim/`, D1 to D9 or a threshold without Max, or Michiel for the physics.
- Commit on the session's own `tactics/...` branch and push it, without asking. Merge, or push anywhere else, only when the
  person asks.

## 5. At the end

Run the checks through `slalom-runner`. Then write in the progress file: what was done, the numbers, what could not be
checked, the usage from `python -I tools/slalom_status.py once`, and the next session. Tell the person in plain language what came out, what
they have to do or decide, and that `/slalom` in a new chat carries on.

## 6. Night mode (`/slalom night`)

By typing `night` the person accepts, for this night, the default of every question in section 14 that is still open. Write
each one in the progress file as "default taken in the night, to confirm". Ask nothing.

1. Do the sessions in this order, as far as you get: 1, 4, 5, 6, 7, 8. Finish one completely (its "done when", the checks, the
   progress file) before the next.
2. After session 5, use the processor while you write code: a first trial training of the start in the fork, in the background.
   Call it a trial: no conclusion about the game comes from it before parity is green.
3. One heavy job at a time on this 4-core PC: a training or a Godot suite, not both. Never start the same run twice; look in the
   progress file and in the list of running processes first.
4. **Stop for the night** at: a stop rule of section 13, a "done when" that still fails after `slalom-thinker` has looked at
   it, anything that needs a change in `Game/sim/`, less than 8 GB free on the disk, or the end of session 8. The feel stop and
   the go or no-go are never skipped. Stopped early with the processor free: a run that only measures (the rule skipper's
   hold-out baseline, more seeds of a trial) may go on.
5. Commit each finished session on its own `tactics/...` branch with the name git has set, and push that branch (Michiel's
   standing permission, 17 December 2026). No name set: do not invent one, leave the work uncommitted and say so. Never push to
   another branch, force a push, merge or delete anything.
6. Keep the progress file current after every step, so that a chat that breaks off (a usage limit, a crash) can go on with
   `/slalom night` in a new chat.
7. End with a **morning report** at the top of the progress file and in the chat, in plain language: what is finished, the
   numbers, what went wrong, which defaults were taken, and what the person has to decide.
