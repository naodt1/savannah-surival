#!/usr/bin/env python3
"""Works out how the mouth moves in every spoken line and cry, 25 times a second, and writes audio/people/mouths.json.
Two letters a moment: how far open (a closed .. z wide open) and its shape (a round as in "oo" .. z broad as in "ee").
Run again after adding lines: python3 build_tools/mouths.py   (needs ffmpeg and numpy)"""
import glob, json, os, subprocess
import numpy as np
RATE, FPS = 16000, 25
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'audio', 'people')
out = {}
for f in sorted(glob.glob(here + '/lines/*.mp3') + glob.glob(here + '/*.wav')):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32); hop = RATE // FPS; win = 800
    if len(x) < win or len(x) > RATE * 14: continue
    x = np.pad(x, (win // 2, win)); n = (len(x) - win) // hop; w = np.hanning(win); fr = np.fft.rfftfreq(win, 1 / RATE)
    s = np.array([np.abs(np.fft.rfft(x[i * hop:i * hop + win] * w)) ** 2 for i in range(n)]) + 1e-12
    voice = s[:, (fr > 120) & (fr < 3200)].sum(1); hiss = s[:, fr > 3600].sum(1); db = 10 * np.log10(voice); top = np.percentile(db, 95)
    opened = np.clip((db - top + 24) / 24, 0, 1) ** 1.5 * np.clip(1.25 - hiss / (voice + hiss) * 1.6, 0.1, 1)      # an s or an f is said with the teeth together
    band = (fr > 350) & (fr < 3200); mid = (s[:, band] * fr[band]).sum(1) / s[:, band].sum(1); loud = opened > 0.2
    lo, hi = np.percentile(mid[loud], [10, 90]) if loud.sum() > 4 else (600, 1600); shape = np.clip((mid - lo) / max(hi - lo, 200), 0, 1); shape = np.where(loud, shape, 0.5)
    shape = np.convolve(np.pad(shape, 1, 'edge'), [0.25, 0.5, 0.25], 'valid')
    out[os.path.splitext(os.path.basename(f))[0]] = ''.join(chr(97 + int(round(a * 25))) + chr(97 + int(round(b * 25))) for a, b in zip(opened, shape))
json.dump(out, open(here + '/mouths.json', 'w'), indent=0, sort_keys=True)
print(len(out), 'recordings,', os.path.getsize(here + '/mouths.json') // 1024, 'KB')
