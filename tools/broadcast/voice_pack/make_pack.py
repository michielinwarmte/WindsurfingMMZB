"""Makes a voice pack: the commentary lines of one heat (Game/dev/voice_pack_list.tscn) in the real
commentator's cloned voice (COMMENTARY_V2_PLAN.md: voice F of the listening test of 28 November 2026,
Chatterbox, MIT), every line checked. The pack holds his voice: it stays outside git
(source/pwa_broadcast/voice_pack/), and public use needs his written OK (PLAN.md, P8).

Two steps, in two Python environments (the cloning program and the checking program need different
versions of the same libraries):

    # 1. make the lines (Chatterbox; ~4 s of work per second of sound on the processor)
    ~/.local/venvs/tts/Scripts/python.exe make_pack.py render <list.json> <pack folder> [--part=0/2] [--threads=6] [--seed=7]
    # 2. check them (speech to text and the length), and write which to make again
    ~/.local/venvs/kokoro/Scripts/python.exe make_pack.py check <list.json> <pack folder>
    # 3. make the failed ones again with another seed (render --redo --seed=8), check again
    #    (check --only_failed); the best take stays
    # 4. what failed every take leaves the pack (moved to rejected/, never chosen by the game)
    ~/.local/venvs/kokoro/Scripts/python.exe make_pack.py reject <pack folder>

How each line is made (measured in the listening test; voice_test/score.py against his delivery):
- copied from a stretch of his own voice for the line's level; the clone comes out 1.5 to 2 semitones
  under the stretch it copies, so each level copies a stretch a little above his pitch for it;
- emotion (exaggeration) 0.6 and pace weight (cfg) 0.5 (0.5 for level 3, a little calmer than a
  shout); the first clone's 0.85 to 1.0 made the pitch swing (Max: "it has a wierd pitch to it");
- turned to one loudness (-18 LUFS), never over -1 dBFS, 5 ms fades: the first test cut the clone's
  peaks off hard, which Max heard as transients.
"""
import json
import os
import sys
import time
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REFS = os.path.join('C:/Users/Max de Dikke/source/pwa_broadcast/voice_test/refs')
# The line's level -> (the stretch of his voice it is copied from, exaggeration, cfg weight).
BY_LEVEL = {1: ('level2_2', 0.6, 0.5), 2: ('level3_1', 0.6, 0.5), 3: ('level4_1', 0.5, 0.5), 4: ('level4_1', 0.6, 0.5)}
LOUDNESS_LUFS = -18.0
PEAK_MAX = 0.89
WORDS_PER_S = 3.5  # his pace at every level (bank/lines.jsonl)
# Words the voice says better spelled another way (the subtitle keeps the game's word; the file's name
# is still made from the game's words): the clone said "gybe" as "guy", "chai" or "jive"; his own
# transcripts write it "jibe".
SPOKEN = {'gybe': 'jibe', 'gybes': 'jibes', 'gybed': 'jibed', 'gybing': 'jibing'}


def spoken(text: str) -> str:
    import re
    return re.sub(r"[A-Za-z]+", lambda m: SPOKEN.get(m.group(0).lower(), m.group(0)) if m.group(0).lower() in SPOKEN else m.group(0), text)


def level_out(samples: np.ndarray, rate: int) -> np.ndarray:
    import pyloudnorm
    samples = np.asarray(samples, dtype=np.float64).reshape(-1)
    loudness = pyloudnorm.Meter(rate).integrated_loudness(samples) if len(samples) > rate * 0.45 else float('nan')
    if np.isfinite(loudness):
        samples = samples * 10.0 ** ((LOUDNESS_LUFS - loudness) / 20.0)
    else:  # too short to measure: by its peak
        samples = samples * (0.5 / max(float(np.abs(samples).max()), 1e-6))
    peak = float(np.abs(samples).max())
    if peak > PEAK_MAX:
        samples = samples * (PEAK_MAX / peak)
    fade = int(0.005 * rate)
    samples[:fade] *= np.linspace(0.0, 1.0, fade)
    samples[-fade:] *= np.linspace(1.0, 0.0, fade)
    return samples.astype(np.float32)


def write_wav(path: str, samples: np.ndarray, rate: int) -> None:
    samples = level_out(samples, rate)
    part = path + '.part'
    with wave.open(part, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes((samples * 32767.0).astype(np.int16).tobytes())
    os.replace(part, path)  # the game only ever sees a whole file


def option(name: str, default: str) -> str:
    for arg in sys.argv:
        if arg.startswith('--%s=' % name):
            return arg.split('=', 1)[1]
    return default


def render(list_path: str, pack: str) -> None:
    import torch
    torch.set_num_threads(int(option('threads', '6')))
    from chatterbox.tts import ChatterboxTTS
    model = ChatterboxTTS.from_pretrained(device='cpu')
    lines = json.load(open(list_path, encoding='utf-8'))['lines']
    part, parts = (int(v) for v in option('part', '0/1').split('/'))
    seed = int(option('seed', '7'))
    redo = '--redo' in sys.argv
    wanted = set()
    if redo:
        check = json.load(open(os.path.join(pack, 'check.json'), encoding='utf-8'))
        wanted = {c['key'] for c in check['lines'] if not c['ok']}
    os.makedirs(pack, exist_ok=True)
    done = 0
    began_all = time.time()
    # By level, so his stretch for a level is read once (prepare_conditionals) and not for every line.
    order = sorted(range(len(lines)), key=lambda i: (int(lines[i]['level']), i))
    level_ready = 0
    for i in order:
        line = lines[i]
        if i % parts != part:
            continue
        path = os.path.join(pack, line['key'] + '.wav')
        if redo:
            if line['key'] not in wanted:
                continue
            path = os.path.join(pack, 'takes', '%s_s%d.wav' % (line['key'], seed))
            os.makedirs(os.path.dirname(path), exist_ok=True)
        elif os.path.exists(path):
            continue
        ref, exaggeration, cfg = BY_LEVEL[int(line['level'])]
        if level_ready != int(line['level']):
            model.prepare_conditionals(os.path.join(REFS, ref + '.wav'), exaggeration=exaggeration)
            level_ready = int(line['level'])
        torch.manual_seed(seed)
        began = time.time()
        wav = model.generate(spoken(line['text']), exaggeration=exaggeration, cfg_weight=cfg)
        samples = wav.squeeze(0).cpu().numpy()
        write_wav(path, samples, model.sr)
        done += 1
        print('%4d L%d %5.1f s in %5.1f s | %s' % (i, line['level'], len(samples) / model.sr, time.time() - began, line['text']), flush=True)
    print('rendered %d lines in %.0f s' % (done, time.time() - began_all), flush=True)


def words(text: str) -> list[str]:
    """A text's words for the check, lower case; "jibe" and "gybe" count as the same word (the voice
    is given "jibe", speech to text writes either)."""
    import re
    same = {v: k for k, v in SPOKEN.items()}
    same.update({'gibe': 'gybe', 'gibes': 'gybes'})  # speech to text's other spelling
    return [same.get(w, w) for w in re.sub(r"[^a-z0-9' ]", ' ', text.lower().replace('-', ' ')).split()]


def judge(asr, path: str, text: str, names: list[str]) -> dict:
    """A take's check: the words right (speech to text told the heat's names beforehand, and the
    names then left out of both sides: it still spells them its own way), its length against his
    pace (the clone says names slowly, so a short line with a name may take twice his time), and no
    babble (a sound drawn out, "loooo", or more words than the line has: the voice program's known
    fault on very short lines)."""
    import difflib
    import re
    import librosa
    y, rate = librosa.load(path, sr=16000, mono=True)
    seconds = len(y) / rate
    prompt = 'Windsurfing slalom commentary: ' + ', '.join(names) + '. A gybe, the mark.'
    said = ' '.join(seg.text for seg in asr.transcribe(y.astype(np.float32), beam_size=2, initial_prompt=prompt)[0])
    name_words = {w for n in names for w in words(n)}
    want = [w for w in words(text) if w not in name_words]
    got = [w for w in words(said) if w not in name_words]
    right = difflib.SequenceMatcher(None, got, want).ratio() if want else 1.0
    expect = max(len(words(text)) / WORDS_PER_S, 0.4)
    length_ok = 0.4 * expect <= seconds <= 2.4 * expect + 0.9
    babble = bool(re.search(r'([a-z])\1{3,}', said.lower())) or len(words(said)) > len(words(text)) + 2
    right_ok = right >= (0.5 if len(want) <= 2 else 0.7) or not want
    # The sport's own word must be heard: "Not the best guy from ..." passed the share above.
    for word in ('gybe', 'gybes', 'gybed', 'gybing'):
        if word in want and word not in got:
            right_ok = False
    return {'said': said.strip(), 'right': right, 'seconds': seconds, 'expect_s': expect, 'babble': babble,
            'ok': bool(length_ok and right_ok and not babble)}


def check(list_path: str, pack: str) -> None:
    from faster_whisper import WhisperModel
    # The large model (already on this PC from the broadcast study): the small one misheard the
    # game's names so often that the words beside them failed too (28 November 2026).
    asr = WhisperModel(option('model', 'large-v3-turbo'), device='cpu', compute_type='int8', cpu_threads=int(option('threads', '12')))
    data = json.load(open(list_path, encoding='utf-8'))
    names = data['sailors']
    out = []
    # --only_failed: only the lines the last check failed (the others keep their result).
    before = {}
    if '--only_failed' in sys.argv and os.path.exists(os.path.join(pack, 'check.json')):
        before = {c['key']: c for c in json.load(open(os.path.join(pack, 'check.json'), encoding='utf-8'))['lines']}
    for line in data['lines']:
        if before.get(line['key'], {}).get('ok'):
            out.append(before[line['key']])
            continue
        path = os.path.join(pack, line['key'] + '.wav')
        if not os.path.exists(path):
            out.append({'key': line['key'], 'text': line['text'], 'ok': False, 'missing': True})
            continue
        best = judge(asr, path, line['text'], names)
        # Other takes (render --redo): the best one becomes the line's file.
        takes_dir = os.path.join(pack, 'takes')
        for take in sorted(os.listdir(takes_dir)) if os.path.isdir(takes_dir) else []:
            if take.startswith(line['key'] + '_s') and take.endswith('.wav'):
                result = judge(asr, os.path.join(takes_dir, take), line['text'], names)
                if (result['ok'], result['right']) > (best['ok'], best['right']):
                    os.replace(path, os.path.join(takes_dir, line['key'] + '_replaced_%d.wav' % int(time.time())))
                    os.replace(os.path.join(takes_dir, take), path)
                    best = result
        out.append(dict(key=line['key'], text=line['text'], level=line['level'], **best))
    good = sum(1 for o in out if o['ok'])
    json.dump({'lines': out, 'good': good, 'all': len(out)}, open(os.path.join(pack, 'check.json'), 'w', encoding='utf-8'), indent=1)
    print('check: %d of %d lines good' % (good, len(out)))
    for o in out:
        if not o['ok']:
            print('  NOT OK %s | %s | heard: %s' % (o['key'][:8], o['text'], o.get('said', 'missing')))


def reject(pack: str) -> None:
    """The lines that failed every take leave the pack (moved to rejected/, not deleted): the game's
    director then never chooses them. Quality above quantity (Max, 28 November 2026)."""
    check_data = json.load(open(os.path.join(pack, 'check.json'), encoding='utf-8'))
    out_dir = os.path.join(pack, 'rejected')
    os.makedirs(out_dir, exist_ok=True)
    moved = 0
    for c in check_data['lines']:
        path = os.path.join(pack, c['key'] + '.wav')
        if not c['ok'] and os.path.exists(path):
            os.replace(path, os.path.join(out_dir, c['key'] + '.wav'))
            moved += 1
            print('  out of the pack: %s' % c['text'])
    print('reject: %d lines moved to %s; %d stay in the pack' % (moved, out_dir, sum(1 for c in check_data['lines'] if c['ok'])))


def main() -> None:
    step = sys.argv[1]
    if step == 'reject':
        reject(sys.argv[2])
        return
    list_path, pack = sys.argv[2], sys.argv[3]
    if step == 'render':
        render(list_path, pack)
    elif step == 'check':
        check(list_path, pack)


if __name__ == '__main__':
    main()
