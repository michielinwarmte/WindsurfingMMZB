# Commentary v2: the feeling of the real stream

Status: **PAUSED by Max, 28 November 2026, evening: "its not good and we are not going to spend more resourshs. good idea but the execution is not good enough jet".** Everything below is kept as it was left; nothing more is built until Max picks it up again. Backlog: E16.S06 (the commentary voice), E11.S13 (the live week). Builds on [PLAN.md](PLAN.md) (the broadcast study, P3, P6 and P7) and [EVENT_WEEK_PLAN.md](EVENT_WEEK_PLAN.md).

## What Max asked

28 November 2026, after watching the live week: "the minimap is way to zoomed out, the commentary is just way to simple. and the voices are to robot like. this system needs to be way more advanced how are we going to do this". His answers to the first plan:

- "why drop 23,425 sentences we can use them en insert the virtual names places etc"
- "learn from the videos plus audio. if you need more download slalom x fuerte livestreams"
- "we need memory and storylines with more complex analyze of the thing going on on the screen"
- "i want exitement from the commentating. the real commentator is a really good example to learn from"; "the real commentating is what i want in game that feeling"
- "no one comentator like the real one" (one commentator, no second voice)
- "use the free ones first" (free voices before paid ones)
- "we can try the real voice i asked" (Max asked the real commentator; a test of his voice is OK)

The minimap was fixed the same hour: at a sea spot the small map shows the race course and 200 m of water round it (`MiniMap.setup(..., frame_course)`).

## What the real commentator does (measured)

From his 23,425 sentences on the five Sotavento 2026 stream days (27 h, `source/pwa_broadcast/bank/lines.jsonl`; speech to text with a time on every word, his voice told apart from the others):

| | The real commentator | The game now |
|---|---|---|
| Sentences to choose from | 23,425 (17,166 different) | 772 |
| Words in a sentence | 6.4 on average, 19 % of them 10 or more | 5.2, 6 % 10 or more |
| Quiet between two sentences | 0.24 s (median); 0.58 s for three in four; 1.6 s for nine in ten | 2.0 to 4.5 s |
| Pace when excited | the same, about 3.5 words a second at every level | quicker (the excited voice) |
| What changes when he is excited | his pitch goes up (the levels are measured by it), he is about 3 dB louder shouting than calm, and his sentences get shorter (7.0 words calm, 5.6 shouting) | pitch, loudness and pace |
| Sentences with a sailor's name | a third | nearly half (364 of 772) |

So the "simple" feeling is not only the words. He talks almost without a break, in bursts of short sentences that run into each other, and the excitement is in his voice going up, not in talking faster. Examples, his own words (stream and second):

- A crash (Z9B7WTnsJhA 6359): "Oh no. It's Jimmy Diaz. Jimmy Diaz. It's Jimmy taking out Vonk. And Benoit Mercer comes underneath all the carnage. And Benoit Mercer is right back in it."
- The title maths (7F2VH96g3oc 22851): "But at the moment, it's still Maciek Rakowski going for the win here. If he won this, he overtakes Prien into third place."
- Memory (Z9B7WTnsJhA 2659): "Upset in the second quarterfinal. Pierre Mortefon. He didn't have his best day yesterday."
- A question to the viewer (EHg3Mo8zXxY 14174): "Lemetier's gone down. Gibson's gone down in a more awkward position. Who's going to get back up?"
- The finish (EHg3Mo8zXxY 3850): "He's gone for the lower line. He's going for it. He's surely got it. What a race from the young Frenchman. He's done it. He's only gone and done it."

## Why the game's commentary sounds simple

1. It uses 772 of his 23,425 sentences. The others were left out because they name real sailors, places or years.
2. It says one line, then waits 2 to 4.5 s. He hardly ever stops.
3. It knows only the heat on the water: nothing about yesterday, the standings, earlier meetings or a sailor's story.
4. It reacts to one moment at a time and never says why something happens.
5. The voice (Piper) is small and flat, and its excited copy talks faster, which he does not.

## The plan

### 1. The words: all his sentences, with the game's names

- Every sentence of his voice is used. The speech-to-text slips are mended ("the prides" was "the riders"), and real names, places, years and numbers become slots the game fills: `{rider}`, `{rider2}`, `{national}`, `{spot}`, `{event}`, `{place}`, `{sail_size}` and so on. VWA for PWA.
- His bursts are kept as **chains**: the sentences he said one after the other, said one after the other in the game, with his gaps. A chain is the unit, not a single line.
- Each sentence and chain gets: the moment, the storyline, what must be true for it to fit (the sailor fell, leads the event, is fourth at the cut, is young, sails a small sail), and his excitement measured from his voice.
- What cannot fit the game (interviews, talk about real life off the water, the stream's own business) is kept in its own file, not deleted.
- Who: agents reading sheets, as the first bank was made, with a script checking every slot and condition.

### 2. Learn from the video and the audio

- Link every sentence to what was on the screen when he said it. The 11 heat replays have video, shot notes (510 beats) and his audio. More comes from the Sotavento Slalom-X replays and streams (Max: "if you need more download slalom x fuerte livestreams"), at a low resolution to save disk.
- Agents label the race on the screen every few seconds (who leads, the gaps, a fall, a mark, a battle, the cut), as the shot notes were made.
- What we learn: which words go with which picture and race situation; how soon after something happens he speaks; when he lets the picture breathe; how his excitement builds through a heat (the start, the first mark, the fight for the cut, the finish).

### 3. Memory and storylines

- The game knows more than any commentator: every place, gap, speed, gybe, fall and line, the standings, every earlier heat of the week.
- A **memory** for every sailor: wins, falls, bad days, earlier meetings, form, the standings and what this heat does to them.
- **Storylines** with a start and an end: the title race, the comeback, the upset, the first win, the young gun and the veteran, the rivalry, the bad day yesterday, the fight for the cut, the gear (a small sail, a heavy sailor).
- **The picture analysed**: who gains and why (the line high or low, the gybe, the speed), a battle forming (the gap closing), the inside at the mark, a crash and who profits, said while it is on the screen.
- One commentator only, like the real one.

### 4. The delivery: his excitement

- Bursts with his gaps, not single lines with silences.
- The excitement follows the race: low before the start, up at the gun, peaks at a crash, a pass at the mark and the finish.
- Names repeated when it matters ("Pietro Colombi. Pietro Colombi!"), questions to the viewer, the build-up before the finish.

### 5. The voice

The listening test of 28 November 2026 is below. The way to the final voice depends on what Max hears.

## Order

1. **Now (done):** the minimap, the voice test.
2. **Night 1, agents, on Max's go:** download the extra replays; the words (all sentences to slots and chains); the race on the screen labelled.
3. **Night 2:** memory, storylines and the delivery in the game; the commentary director reworked to speak in chains.
4. **The voice** for all of it, by the way the test chooses.
5. Max watches and listens.

## The brief for night 1 (on Max's go)

**Data first.** His 23,425 sentences come from the five Sotavento 2026 stream days, of which we have only the sound (27 h). Their **video at 360p** (about 5 to 7 GB, an estimate) gives every sentence its picture: what was on the screen when he said it. With the 11 heat replays (video, shot notes and sound) that is all we need to start; more Sotavento Slalom-X streams and replays only if the numbers are thin (Max's OK is there). `tools/broadcast/fetch.py` downloads, `frame_strip.py` takes the pictures.

**The words** (a script, then agents reading sheets):
1. A script makes the chains (his sentences one after the other with gaps under 0.7 s, by the same voice), puts in the slots the name tools already found (`{rider}` in 7,816 sentences, `{place}` in 1,042), and turns years, sail sizes, ages and places in a race into slots of their own.
2. Agents read the chains in sheets: mend the speech-to-text slips, check the slots, write the storyline and what must be true for the chain to fit, set aside what cannot fit (in its own file).
3. A script checks every chain: its slots are known to the game, its conditions are ones the game can tell, nothing of the real world is left (a real name, a real place, a year).

**The pictures** (agents, as the shot notes were made): for every chain, what the picture shows when he speaks (the leader, a pack, a mark, a fall, a battle, the finish) and how far into the heat it is. The numbers it gives: what he says for which picture and moment, how soon after it, how his excitement goes through a heat.

**Stops:** after the data (how much, how good), and after the chains (a sample of 50 for Max to read with the game's names in).

**Not that night:** the game's code. The memory, storylines and the delivery in chains come in night 2, built on what night 1 measured.

## What the voice test found

28 November 2026, on this PC (the processor; the AMD graphics card is not used by these programs). Six of his stretches, with the game's names, said by five voices beside his own sound. The page: `C:\Users\Max de Dikke\source\pwa_broadcast\voice_test\index.html` (outside git: it holds his voice). Made by `render.py`, measured by `measure.py` in that folder.

| Voice | Licence | Speed on the processor | Words heard right | The names |
|---|---|---|---|---|
| A. Piper, the game's voice now | research-only base voice | 11 times faster than real time | 82 % | mangled ("pyrocolumbi" for Pietro Colombi) |
| B. Kokoro, George | Apache 2.0 | about 4 times faster than real time | 85 % | partly ("Pyotrho Columbi") |
| C. Kokoro, Lewis | Apache 2.0 | about 4 times faster than real time | 87 % | mostly right |
| D. Chatterbox, its own voice | MIT | 4.5 times slower than real time | 86 % | mostly right |
| E. Chatterbox, cloned from 10 s of the real commentator | MIT (his voice: his OK) | 4.5 times slower than real time | 89 % | the clearest |

"Words heard right" is speech to text of the sound against the words (it also misspells some names, so no voice reaches 100 %). How much the pitch and the loudness move did not separate the voices (3.5 to 3.9 semitones and 4.7 to 6.5 dB for the new ones); the ear decides, not those numbers.

What the speed means:
- **A clone of his voice cannot be made live** while the game sails a heat on this processor: it is made **ahead of time**. About two thirds of his sentences have no name in them; those are made once. The names are made on their own in a few tones, which fits how he talks ("Pietro Colombi. Pietro Colombi!"): 64 names in 4 tones is about 20 minutes (an estimate). Sentences with a name inside are made per sailor only for the most used ones. 5,000 chains of 6 s would take about 37 hours of the processor (an estimate): a few nights, or less if the graphics card can be made to help (not tried).
- **Kokoro can be made live** (4 times faster than real time) but is not his voice and has less excitement.
- The clone takes its tone from the stretch it copies: a calm stretch of his for calm lines, an excited one for excited lines. More stretches (of each level, from all 27 h) should give more of his range.

The way on depends on what Max hears: if E feels like him, his voice made ahead of time; if not, the best free one live.

### Max's choice and the first refinement (28 November 2026, evening)

Max: "E feels good but the voice needs some refinement. it has a wierd pitch to it".

- **A mix-up found:** voice D was not Chatterbox's own voice. Chatterbox, given no voice to copy, keeps the last one it copied, so D was the clone too, copied from one calm stretch for every line. `render.py` now puts its own voice back.
- **What was wrong with E's pitch**, measured against his own delivery of the same words (`score.py`; pitch by pyin): its pitch ranged 1.3 semitones more than his (it swung up and down where he holds a high, steady voice), it was jumpier from moment to moment, and its height was 2.0 semitones off on average (3 too high at the finish, 3 to 3.5 too low elsewhere). The causes: the emotion setting turned up to 0.85 and 1.0 for the excited lines, and stretches to copy whose pitch did not match the line.
- **The refinement:** new stretches of his voice per excitement level (`cut_level_refs.py`: 9 to 11 s, all clearly his, pitch steady, none sharing words with the test), six settings tried (`sweep.py`), the best kept: emotion 0.6, pace weight 0.5, each passage copied from a stretch a little above its own pitch (the clone comes out 1.5 to 2 semitones under the stretch it copies).
- **Result, voice F on the page:** pitch range +0.5 semitones against his (E +1.3), as steady as his (E jumpier), height 1.3 semitones off (E 2.0); the score against his delivery 1.77 (E 3.95, lower is nearer).
- **Still to do:** a stretch per level chosen so the clone's output lands on his pitch for that level (a calibration, once); the game's names spelled for this voice as they are for Piper (`voice_spellings`; "Koen Zeilstra" still comes out wrong).

### F chosen, the transients, and the first showcase in the game (28 November 2026, evening)

Max: "F is good. sometimes sounds like transients or something. can you give me a showcase of a small bit in game now or is it to early?", then "quality above quantity".

- **The transients:** the clone's sound sometimes went over full scale, and the test's save cut those peaks off hard (2 to 25 cut samples in every passage; his real sound has none). Now every line is turned to one loudness (-18 LUFS), never over -1 dBFS, with 5 ms fades (`make_pack.py`, `voice_test/sweep.py`); F was made again that way (the old take kept in `voice_test/out_refined/`).
- **Chatterbox Turbo** (the same maker's faster model, also in the package): 2.0 s of work per second of sound against F's 4 to 5, its pitch as near his (score 1.52 against F's 1.77) but fewer words right (83 % against 86 %) and no emotion setting. Not live either. Max: quality above quantity, so F stays; Turbo is on the page as G for comparison.
- **The showcase:** a **voice pack** for one heat, made ahead of time. `Game/dev/voice_pack_list.tscn` lists the lines of round 1, heat 1 of a new week with the slots filled for its eight sailors as the game fills them (519 lines: per moment his five most said lines without a name, the most said one with a name for each sailor, three for "identify", two with a place; no finals, no "{rider} in {place}"); `tools/broadcast/voice_pack/make_pack.py` makes them in F's voice (his stretch for each level read once) and checks each (speech to text with the names left out, its length against his pace); a failed line is made again with another seed and the better take kept. In the game `--commentary_voice_pack=<folder>`: no speech program, every line played from the pack as it is (no rate change: it would shift his pitch; his loudness by level, `voice_pack_db_by_level`, measured), and the director only chooses lines whose sound is in the pack (`CommentaryDirector.can_say`), so every line heard is his voice. The play folder's launcher "0 SHOWCASE" starts a new week in its own save (`--event_save=voice_showcase`), so it always begins with that heat.
- **What it is not yet:** the words are still the game's present lines (his short ones); his own chains and the storylines are night 1 and 2. After heat 1 the other heats have other sailors, so only the lines without a name are said.
- **Speed:** about 11 s of the processor per line of 2 s (5 times slower than real time with the fixed cost of each line): a heat's pack of 519 lines is about 1.5 hours.

### Paused (28 November 2026, about 20:30)

Max played the showcase (428 lines: 111 of his real takes, the rest the clone at his pace): "its not good and we are not going to spend more resourshs. good idea but the execution is not good enough jet". What was learnt, for whoever picks it up:
- The clone was judged on long passages (10 to 15 s) and liked there (F); on the game's short lines (1 to 3 s) it talks slowly (2.5 words a second against his 3.4), drags the names out and sounds sung. Test any voice on the game's own short lines first, and check its pace against his.
- His own recorded takes are the most like him; they exist only for sentences without a name.
- Speaker likeness and pitch spread did not catch the fault (a short clip of him scores as low as the clone); pace did.
- Making a heat's lines on this processor took about 3 hours with the checks. Nothing here is committed; the pack, the tools and the play folder `source/WindsurfingMMZB-play-28nov2026-voice-showcase` are kept.
