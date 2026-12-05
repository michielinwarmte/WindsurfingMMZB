"""His real voice in the voice pack (Max, 28 November 2026, on the showcase: "he is sometimes singing and
doing wierd stuff", "make it good like the real voice"). A line of the pack without a slot is a
sentence he really said on the 2026 streams: its sound is cut from the stream (his best take of it)
in place of the clone's. The clone's file is kept in <pack>/clone_replaced/.

Which take: every time he said exactly those words (bank/lines.jsonl, his voice >= 0.88), with room
before and after (the sentences of every voice on the stream, media/<id>/sentences.jsonl, at least
0.08 s away, so no other word is cut in), the nearest to the line's level; of the best three, the one
most like his voice print (WeSpeaker; at least 0.7: a short clip of him scores lower than a long one,
and the transcript already said it is his voice). Cut with a little of the gaps, 15 ms fades, one
loudness (-18 LUFS, at most -1 dBFS) as the clone's lines.

    ~/.local/venvs/kokoro/Scripts/python.exe real_clips.py <list.json> <pack folder>
    ~/.local/venvs/kokoro/Scripts/python.exe real_clips.py <list.json> <pack folder> --measure   (the clone's lines: likeness and pitch swing)
"""
import collections
import json
import os
import re
import sys
import wave

import numpy as np

ROOT = 'C:/Users/Max de Dikke/source/pwa_broadcast'
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'Game')
RATE = 24000


def key_of(text: str) -> str:
    """The words to match his transcripts by (they write "jibe" where the game writes "gybe")."""
    same = {'gybe': 'jibe', 'gybes': 'jibes', 'gibe': 'jibe'}
    return ' '.join(same.get(w, w) for w in re.sub(r"[^a-z0-9' ]", ' ', text.lower().replace('-', ' ')).split())


def bank_lines() -> dict:
    out = {}
    for name in ['commentary_bank.json', 'commentary_bank_event.json']:
        for line in json.load(open(os.path.join(GAME, 'race', 'commentary', name), encoding='utf-8'))['lines']:
            out[line['id']] = line
    return out


def cut(video: str, start_s: float, seconds: float) -> np.ndarray:
    import av
    path = os.path.join(ROOT, 'media', video, 'audio.webm')
    if not os.path.exists(path):
        path = os.path.join(ROOT, 'media', video, 'video.mp4')
    container = av.open(path)
    stream = container.streams.audio[0]
    container.seek(int(max(0.0, start_s - 2.0) / stream.time_base), stream=stream)
    resampler = av.AudioResampler(format='s16', layout='mono', rate=RATE)
    chunks, got_start = [], None
    for frame in container.decode(stream):
        t = float(frame.pts * stream.time_base)
        for out in resampler.resample(frame):
            if got_start is None:
                got_start = t
            chunks.append(out.to_ndarray().reshape(-1))
        if t > start_s + seconds + 1.0:
            break
    container.close()
    audio = np.concatenate(chunks).astype(np.float32) / 32768.0
    first = int((start_s - got_start) * RATE)
    return audio[max(0, first):max(0, first) + int(seconds * RATE)]


def level_out(samples: np.ndarray) -> np.ndarray:
    import pyloudnorm
    samples = samples.astype(np.float64)
    loudness = pyloudnorm.Meter(RATE).integrated_loudness(samples) if len(samples) > RATE * 0.45 else float('nan')
    if np.isfinite(loudness):
        samples = samples * 10.0 ** ((-18.0 - loudness) / 20.0)
    else:
        samples = samples * (0.5 / max(float(np.abs(samples).max()), 1e-6))
    peak = float(np.abs(samples).max())
    if peak > 0.89:
        samples = samples * (0.89 / peak)
    fade = int(0.015 * RATE)
    samples[:fade] *= np.linspace(0.0, 1.0, fade)
    samples[-fade:] *= np.linspace(1.0, 0.0, fade)
    return samples.astype(np.float32)


def write_wav(path: str, samples: np.ndarray) -> None:
    with wave.open(path + '.part', 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((samples * 32767.0).astype(np.int16).tobytes())
    os.replace(path + '.part', path)


class Likeness:
    def __init__(self) -> None:
        import sherpa_onnx
        config = sherpa_onnx.SpeakerEmbeddingExtractorConfig(model=ROOT + '/models/wespeaker_en_voxceleb_resnet34_LM.onnx', num_threads=8)
        self.extractor = sherpa_onnx.SpeakerEmbeddingExtractor(config)
        his = np.load(ROOT + '/models/main_voice_fuerteventura_2026.npy').reshape(-1)
        self.his = his / np.linalg.norm(his)

    def of(self, samples: np.ndarray, rate: int = RATE) -> float:
        from scipy.signal import resample_poly
        a = resample_poly(samples, 16000, rate).astype(np.float32) if rate != 16000 else samples.astype(np.float32)
        stream = self.extractor.create_stream()
        stream.accept_waveform(16000, a)
        stream.input_finished()
        e = np.array(self.extractor.compute(stream))
        return float(np.dot(e / np.linalg.norm(e), self.his))


def neighbours() -> dict:
    """Every voice's sentences per stream, in time order (start, end)."""
    out = {}
    for path in os.listdir(os.path.join(ROOT, 'media')):
        f = os.path.join(ROOT, 'media', path, 'sentences.jsonl')
        if os.path.exists(f):
            out[path] = sorted((r['start'], r['end']) for r in map(json.loads, open(f, encoding='utf-8')))
    return out


def room(spans: list, start: float, end: float) -> tuple[float, float]:
    """The free time before and after a sentence on its stream."""
    before, after = 9.0, 9.0
    for s, e in spans:
        if e <= start + 0.01:
            before = min(before, start - e)
        elif s >= end - 0.01:
            after = min(after, s - end)
        elif not (abs(s - start) < 0.02 and abs(e - end) < 0.02):
            return -1.0, -1.0  # another sentence overlaps it
    return before, after


def real_takes(list_path: str, pack: str) -> None:
    data = json.load(open(list_path, encoding='utf-8'))
    bank = bank_lines()
    said = collections.defaultdict(list)
    for r in map(json.loads, open(os.path.join(ROOT, 'bank', 'lines.jsonl'), encoding='utf-8')):
        if r['voice_main'] >= 0.88 and not r['slots'] and not r['flags']:
            said[key_of(r['text'])].append(r)
    spans = neighbours()
    like = Likeness()
    os.makedirs(os.path.join(pack, 'clone_replaced'), exist_ok=True)
    real, kept_clone = 0, []
    for entry in data['lines']:
        line = bank.get(entry['id'])
        path = os.path.join(pack, entry['key'] + '.wav')
        if line is None or line['slots'] or not os.path.exists(path):
            continue
        if os.path.exists(os.path.join(pack, 'clone_replaced', entry['key'] + '.wav')):
            continue  # his real take is in already
        candidates = []
        for r in said.get(key_of(entry['text']), []):
            before, after = room(spans.get(r['video'], []), r['start'], r['end'])
            if before < 0.08 or after < 0.08:
                continue
            candidates.append((abs(r['level'] - entry['level']), -r['voice_main'], -r['sure'], r, before, after))
        candidates.sort(key=lambda c: c[:3])
        best = None
        for _, _, _, r, before, after in candidates[:3]:
            lead = min(0.08, before / 2.0)
            tail = min(0.15, after / 2.0)
            audio = cut(r['video'], r['start'] - lead, r['seconds'] + lead + tail)
            if len(audio) < RATE * 0.25:
                continue
            score = like.of(audio)
            if best is None or score > best[0]:
                best = (score, audio, r)
        # The transcript already told his voice from the others (voice_main >= 0.88 for the sentence);
        # the voice print scores a short clip lower even when it is him, so here it only picks the
        # best take and keeps out a wrong voice.
        if best is None or best[0] < 0.7:
            kept_clone.append((entry['text'], 'no clean take' if best is None else 'likeness %.2f' % best[0]))
            continue
        os.replace(path, os.path.join(pack, 'clone_replaced', entry['key'] + '.wav'))
        write_wav(path, level_out(best[1]))
        real += 1
        print('real %.2f %s@%.1f | %s' % (best[0], best[2]['video'], best[2]['start'], entry['text']), flush=True)
    print('his real voice: %d lines; the clone kept for %d without a clean take of his:' % (real, len(kept_clone)))
    for text, why in kept_clone:
        print('  clone kept (%s): %s' % (why, text))


def measure(list_path: str, pack: str) -> None:
    """The clone's lines (those with a name): likeness to his voice print and how far the pitch swings
    (the spread in semitones, yin), beside his real takes in the pack."""
    import librosa
    data = json.load(open(list_path, encoding='utf-8'))
    like = Likeness()
    real_keys = set(os.path.splitext(f)[0] for f in os.listdir(os.path.join(pack, 'clone_replaced'))) if os.path.isdir(os.path.join(pack, 'clone_replaced')) else set()
    rows = []
    for entry in data['lines']:
        path = os.path.join(pack, entry['key'] + '.wav')
        if not os.path.exists(path):
            continue
        y, rate = librosa.load(path, sr=16000, mono=True)
        f0 = librosa.yin(y, fmin=70, fmax=500, sr=rate, frame_length=1024, hop_length=160)
        rms = librosa.feature.rms(y=y, frame_length=1024, hop_length=160)[0][:len(f0)]
        f0 = f0[: len(rms)][rms > rms.max() * 0.1]
        spread = float(np.std(12 * np.log2(f0 / np.median(f0)))) if len(f0) > 10 else 0.0
        rows.append({'key': entry['key'], 'text': entry['text'], 'level': entry['level'], 'real': entry['key'] in real_keys,
                     'likeness': like.of(y, 16000), 'spread': spread, 'seconds': len(y) / rate})
    json.dump(rows, open(os.path.join(pack, 'measure.json'), 'w', encoding='utf-8'), indent=1)
    for real in (True, False):
        part = [r for r in rows if r['real'] == real]
        if part:
            print('%s: %d lines, likeness %.2f (10 %% under %.2f), pitch spread %.1f st (10 %% over %.1f)' % (
                'his real takes' if real else 'the clone', len(part), np.mean([r['likeness'] for r in part]),
                np.percentile([r['likeness'] for r in part], 10), np.mean([r['spread'] for r in part]),
                np.percentile([r['spread'] for r in part], 90)))


def main() -> None:
    if '--measure' in sys.argv:
        measure(sys.argv[1], sys.argv[2])
    else:
        real_takes(sys.argv[1], sys.argv[2])


if __name__ == '__main__':
    main()
