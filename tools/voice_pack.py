"""Makes the voice pack's voices: Brendan's lines (from Lines.reds) and the airlocks' announcer, with Kokoro-82M, an open voice model
(Apache licence 2.0, https://huggingface.co/hexgrad/Kokoro-82M). Nobody's voice is imitated. The other sounds are not touched.

    python voice_pack.py <model folder> [--only id,id] [--to folder]

The model folder is a download of https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX: tokenizer.json, onnx/model.onnx (the half-
precision one gives silence on some lines) and voices/am_puck.bin, am_fenrir.bin, af_heart.bin. Needs ffmpeg on PATH and the packages misaki,
spacy with en_core_web_sm, espeakng-loader, phonemizer-fork, onnxruntime, numpy, scipy, soundfile. Afterwards: python voices.py (the list)."""
from paths import script
import argparse, json, os, re, subprocess, sys, tempfile, time, warnings
warnings.filterwarnings('ignore')
import numpy as np
AUDIO = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'voices', 'r6', 'audioware', 'CrystalPalace')
MOD = script('')
BRENDAN, BRENDAN_SPEED = {'am_puck': 0.6, 'am_fenrir': 0.4}, 0.88
ANNOUNCER, ANNOUNCER_SPEED = 'af_heart', 0.95
# what is said another way than the model would (its own notation)
SAY = [(r'\bNCX\b', 'N C X'), (r'\bBroseph\b', '[Broseph](/bɹˈOsəf/)'), (r'\b(the|a) can (?=say|opening)', r'\1 [can](/kˈæn/) '), (r'\bCans\b', '[Cans](/kˈænz/)')]
# (words, the pause after them in seconds, half tones up); the doors open 5.6 s after the first line starts
LINES = {'airlock_pressure': [('Pressure differential detected.', 0.40, 0), ('Pressure stabilizing.', 0.40, 0), ('Please wait.', 0, 0)],
         'airlock_welcome': [('Operation completed.', 0.38, 0), ('Operation completed.', 0.42, -0.7), ('Welcome to the Crystal Palace.', 0, 0)],
         'airlock_departure': [('Operation completed.', 0.38, 0), ('Operation completed.', 0.42, -0.7), ('Orbital Air wishes you a pleasant flight.', 0, 0)]}
CHAIN = ('silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.06,areverse,silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.06,areverse,'
         'apad=pad_dur=0.12,highpass=f=75,equalizer=f=3000:t=q:w=1.2:g=1.5,acompressor=threshold=-22dB:ratio=2:attack=12:release=180:makeup=1.5')


class Voice:
    def __init__(self, folder):
        import onnxruntime as ort
        from misaki import en, espeak
        self.folder, self.styles = folder, {}
        self.vocab = json.load(open(os.path.join(folder, 'tokenizer.json'), encoding='utf-8'))['model']['vocab']
        self.net = ort.InferenceSession(os.path.join(folder, 'onnx', 'model.onnx'), providers=['CPUExecutionProvider'])
        self.sounds = en.G2P(trf=False, british=False, fallback=espeak.EspeakFallback(british=False), unk='?')

    def style(self, name):
        if name not in self.styles:
            self.styles[name] = np.fromfile(os.path.join(self.folder, 'voices', name + '.bin'), np.float32).reshape(-1, 1, 256)
        return self.styles[name]

    def say(self, text, who, speed):
        """24 kHz, mono"""
        for a, b in SAY: text = re.sub(a, b, text)
        ids = [self.vocab[c] for c in self.sounds(text)[0] if c in self.vocab]
        style = sum(self.style(n) * w for n, w in who.items()) if isinstance(who, dict) else self.style(who)
        x = self.net.run(None, {'input_ids': np.array([[0] + ids + [0]], np.int64), 'style': style[len(ids)].astype(np.float32), 'speed': np.array([speed], np.float32)})[0]
        x = np.asarray(x, np.float32).reshape(-1)
        assert np.isfinite(x).all() and np.abs(x).max() > 0.05, 'silence: ' + text
        return x


def loudness(path, before=''):
    e = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', (before + ',' if before else '') + 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr
    return float(re.search(r'I:\s+(-?[\d.]+)', e[e.rfind('Summary:'):])[1])


def encode(wav, mp3, before, lufs, peak, rate, bits):
    gain = lufs - loudness(wav, before)
    af = (before + ',' if before else '') + 'volume=%.2fdB,alimiter=limit=%.4f:attack=1:release=60:level=disabled,aresample=%d' % (gain, 10 ** ((peak - 0.5) / 20), rate)
    subprocess.run(['ffmpeg', '-hide_banner', '-v', 'error', '-y', '-i', wav, '-af', af, '-ac', '1', '-ar', str(rate), '-c:a', 'libmp3lame', '-b:a', bits, '-id3v2_version', '0',
                    '-write_xing', '1', '-map_metadata', '-1', mp3], check=True)


def announce(voice, parts, R=44100, at=0.72, tail=1.0):
    """a chime (880, then 698 Hz: a small bell), the words through a loudspeaker, a little room"""
    from scipy.signal import resample_poly, butter, sosfilt, fftconvolve
    noise = np.random.default_rng(77)

    def bell(f, a):
        t = np.arange(int(R * 0.9)) / R
        return a * (np.sin(2 * np.pi * f * t) * np.exp(-t / 0.30) + 0.28 * np.sin(4 * np.pi * f * t) * np.exp(-t / 0.20) + 0.20 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t / 0.12)) * np.minimum(1, t / 0.004)
    words = []
    for text, gap, half in parts:
        x = voice.say(text, ANNOUNCER, ANNOUNCER_SPEED); n = 240
        k = np.where(np.convolve(np.abs(x), np.ones(n) / n, 'same') > 0.006)[0]; x = resample_poly(x[max(0, k[0] - 480):k[-1] + 720], 147, 80)
        if half: f = 2 ** (half / 12); x = np.interp(np.arange(int(len(x) / f)) * f, np.arange(len(x)), x)
        words += [x / np.abs(x).max() * 0.8, np.zeros(int(R * gap))]
    s = np.concatenate(words); y = np.zeros(int(R * at) + len(s) + int(R * tail)); b = bell(880, 0.30); y[:len(b)] += b
    b = bell(698.46, 0.34); y[int(R * 0.30):int(R * 0.30) + len(b)] += b
    p = np.tanh(1.7 * sosfilt(butter(3, [260, 6200], 'band', fs=R, output='sos'), s)) / np.tanh(1.7); y[int(R * at):int(R * at) + len(p)] += 0.62 * p
    n = int(R * 0.9); room = sosfilt(butter(2, [350, 4500], 'band', fs=R, output='sos'), noise.standard_normal(n) * np.exp(-np.arange(n) / (R * 0.13))); room /= np.sqrt((room ** 2).sum())
    y = y + 0.17 * fftconvolve(y, room)[:len(y)]; y[-int(R * 0.25):] *= np.linspace(1, 0, int(R * 0.25))
    return y * 0.86 / np.abs(y).max()


def brendan():
    t = open(os.path.join(MOD, 'Lines.reds'), encoding='utf-8').read()
    names = re.search(r'let names = \[(.*?)\]', t)[1].replace('"', '').split(', ')
    parts = re.split(r'\n      case (\d+): return \[', t)[1:]
    for k, body in zip(parts[::2], parts[1::2]):
        for j, s in enumerate(re.findall(r'"((?:[^"\\]|\\.)*)"', body.split('];')[0])):
            yield '%s_%02d' % (names[int(k)].lower(), j + 1), s.replace('\\"', '"')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('model'); ap.add_argument('--only', default=''); ap.add_argument('--to', default=AUDIO)
    a = ap.parse_args(); only = set(a.only.split(',')) - {''}
    import soundfile as sf
    voice, t0, n = Voice(a.model), time.time(), 0
    os.makedirs(os.path.join(a.to, 'brendan'), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, 'take.wav')
        for i, s in brendan():
            if only and i not in only: continue
            sf.write(wav, voice.say(s, BRENDAN, BRENDAN_SPEED), 24000, subtype='PCM_16'); encode(wav, os.path.join(a.to, 'brendan', i + '.mp3'), CHAIN, -17, -2.0, 24000, '64k'); n += 1
            print('%4d %-26s %s' % (n, i, s), flush=True)
        for i, parts in LINES.items():
            if only and i not in only: continue
            sf.write(wav, announce(voice, parts), 44100, subtype='PCM_16'); encode(wav, os.path.join(a.to, i + '.mp3'), '', -16.4, -1.9, 44100, '96k'); n += 1
            print('%4d %-26s %s' % (n, i, ' '.join(p[0] for p in parts)), flush=True)
    print(n, 'clips in', round(time.time() - t0), 's')


if __name__ == '__main__':
    main()
