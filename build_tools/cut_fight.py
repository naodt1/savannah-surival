"""Lions fighting and threatening. Made with ElevenLabs, trimmed and levelled here.   python3 build_tools/cut_fight.py build_tools/recordings/fight"""
import sys, subprocess, tempfile, pathlib
import numpy as np
from scipy.io import wavfile
from scipy import signal
SRC = pathlib.Path(sys.argv[1]); OUT = pathlib.Path(__file__).parent.parent / 'audio'; R = 44100
for f in sorted(SRC.glob('*.mp3')):
    with tempfile.NamedTemporaryFile(suffix='.wav') as t:
        subprocess.run(['afconvert', '-f', 'WAVE', '-d', f'LEI16@{R}', '-c', '1', f, t.name], check=True); x = wavfile.read(t.name)[1].astype(float) / 32768
    x = signal.sosfiltfilt(signal.butter(2, 38, 'high', fs=R, output='sos'), x); e = np.sqrt(np.maximum(signal.fftconvolve(x ** 2, np.ones(1764) / 1764, 'same'), 0)); on = np.where(e > e.max() * 10 ** (-26 / 20))[0]
    a = max(on[0] - int(.02 * R), 0); b = min(on[-1] + int(.2 * R), len(x)); x = x[a:b]; n = int(.012 * R); x[:n] *= np.linspace(0, 1, n); n = int(.35 * R); x[-n:] *= np.linspace(1, 0, n) ** 1.5
    x *= 10 ** ((-1.0 if f.stem.startswith('fight') else -4.0) / 20) / np.abs(x).max(); wavfile.write(OUT / (f.stem + '.wav'), R, (x * 32767).astype(np.int16))
    F = np.abs(np.fft.rfft(x)) ** 2; q = np.fft.rfftfreq(len(x), 1 / R); lv = [20 * np.log10(np.sqrt((x[i:i + R // 4] ** 2).mean()) + 1e-6) for i in range(0, len(x) - R // 4, R // 4)]
    print(f'{f.stem:8s} {len(x) / R:4.2f} s, centre {(F * q).sum() / F.sum():4.0f} Hz, below 500 Hz {F[q < 500].sum() / F.sum():.0%}, quarter seconds', ' '.join(f'{v:.0f}' for v in lv))
