"""The voices of the pride: lionesses, cubs and half-grown lions, and the soft sounds of a cuddle. Made with ElevenLabs, trimmed and levelled here,
   and measured for the jaws (audio/roars.json).   python3 build_tools/cut_roars.py build_tools/recordings/roars"""
import sys, json, subprocess, tempfile, pathlib
import numpy as np
from scipy.io import wavfile
from scipy import signal
SRC = pathlib.Path(sys.argv[1]); OUT = pathlib.Path(__file__).parent.parent / 'audio'; R = 44100
WHAT = {'she_roar1': 'she1', 'she_roar2': 'she2', 'she_roar3': 'she3', 'she_roar4': 'she4', 'she_bout1': 'bout1', 'she_bout2': 'bout2', 'young_roar1': 'half1', 'young_roar2': 'half2', 'young_roar3': 'half3', 'young_roar4': 'half4',
        'cub_roar1': 'tiny1', 'cub_roar2': 'tiny2', 'cub_roar3': 'tiny3', 'cub_roar4': 'tiny4', 'hum1': 'hum1', 'hum2': 'hum2', 'hum3': 'hum3', 'mew2': 'mew2', 'mew3': 'mew3'}
LOUD = {'she': -1.0, 'you': -3.0, 'cub': -4.0, 'hum': -7.0, 'mew': -7.0}
J = json.loads((OUT / 'roars.json').read_text())
for name, f in WHAT.items():
    with tempfile.NamedTemporaryFile(suffix='.wav') as t:
        subprocess.run(['afconvert', '-f', 'WAVE', '-d', f'LEI16@{R}', '-c', '1', SRC / (f + '.mp3'), t.name], check=True); x = wavfile.read(t.name)[1].astype(float) / 32768
    x = signal.sosfiltfilt(signal.butter(2, 140 if name[:3] in ('cub', 'mew') else 38, 'high', fs=R, output='sos'), x)      # no rumble of wind below the voice
    e = np.sqrt(np.maximum(signal.fftconvolve(x ** 2, np.ones(1764) / 1764, 'same'), 0)); on = np.where(e > e.max() * 10 ** (-30 / 20))[0]
    a = max(on[0] - int(.05 * R), 0); b = min(on[-1] + int(.25 * R), len(x)); x = x[a:b]; n = int(.012 * R); x[:n] *= np.linspace(0, 1, n); n = int(.22 * R); x[-n:] *= np.linspace(1, 0, n) ** 1.5
    x *= 10 ** (LOUD[name[:3]] / 20) / np.abs(x).max(); wavfile.write(OUT / (name + '.wav'), R, (x * 32767).astype(np.int16)); note = ''
    if name[:3] not in ('hum', 'mew'):
        k = R // 20; v = np.array([np.sqrt((x[i:i + k] ** 2).mean()) for i in range(0, len(x), k)]); v = np.clip((v / v.max() - .06) / .94, 0, 1) ** .7; J[name] = {'env': [round(float(q), 2) for q in v], 'hit': round(float(np.argmax(v > .8)) / 20, 2)}; note = f"opens at {J[name]['hit']} s"
    print(f'{name:12s} {len(x) / R:5.2f} s {note}')
(OUT / 'roars.json').write_text(json.dumps(J))
