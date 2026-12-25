"""Cuts the trailer: the shots filmed by trailer.gd, the voices, the music and the game's own sounds.
   python3 build_tools/trailer.py <folder with the shots> <folder with the recordings> <film.mp4> [draft]"""
import sys, subprocess, pathlib, re, types
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
SHOTS, SND, OUT = map(pathlib.Path, sys.argv[1:4]); DRAFT = 'draft' in sys.argv[4:]
HERE = pathlib.Path(__file__).parent; GAME = HERE.parent; W, H, FPS, SR = 1920, 1080, 60, 48000; BAR = 132
TMP = OUT.parent / (OUT.stem + '_parts'); TMP.mkdir(exist_ok=True)
mod = types.ModuleType('posters'); mod.__file__ = str(HERE / 'make_posters.py'); src = (HERE / 'make_posters.py').read_text(); old = sys.argv; sys.argv = ['x', '.', '.', '-']; exec(src[:src.index('for w in WHAT')], mod.__dict__); sys.argv = old
def ff(*a): subprocess.run(['ffmpeg', '-v', 'error', '-y', *map(str, a)], check=True)

# ------------------------------------------------------------ the picture: end time, shot, first second used, speed, filters
WARM = 'eq=contrast=1.09:saturation=1.16:gamma=1.10'; POOL = 'crop=1690:950:115:50,scale=1920:1080:flags=lanczos,' + WARM; NIGHT = 'eq=contrast=1.10:saturation=0.95:gamma=0.92'; FIRE = 'eq=contrast=1.06:saturation=0.92:gamma=1.04'; DIM = 'eq=contrast=1.04:saturation=0.9:gamma=1.25'
CUTS = [
    (3.2, 'fire_wide', 0.1, 1, NIGHT + ',fade=in:0:70'), (5.6, 'fire_low', 0.0, 1, FIRE), (7.0, 'fire_wide', 2.6, 1, NIGHT), (8.9, 'fire_low', 2.4, 1, FIRE), (9.6, None, 0, 1, ''),
    (14.4, 'dawn_walk', 0.2, 1, WARM + ',fade=in:0:45'), (18.4, 'dawn_face', 0.0, 1, WARM),
    (22.2, 'stalk_front', 0.05, 1, WARM), (24.0, 'stalk_back', 0.8, 1, WARM), (25.8, 'herd_look', 0.4, 1, WARM), (26.4, None, 0, 1, ''),
    (28.8, 'chase_side', 1.0, 1, WARM), (31.2, 'chase_front', 0.7, 1, WARM), (33.6, 'pounce', 1.5, 1, WARM),
    (36.0, 'elephant', 1.4, 1, WARM), (37.8, 'rhino', 0.85, 1, WARM), (40.2, 'rival_meet', 0.8, 1, WARM), (41.4, 'rival_roar', 0.6, 1, WARM), (43.2, 'rival_fight', 0.6, 1, WARM),
    (43.8, 'kind_0', 0.3, 1, WARM), (44.4, 'kind_1', 0.3, 1, WARM), (45.0, 'kind_2', 0.3, 1, WARM), (45.6, 'kind_3', 0.3, 1, WARM),
    (48.6, 'pride_rest', 0.5, 1, WARM + ',fade=in:0:20'), (51.0, 'cub', 0.3, 1, WARM), (54.4, 'hyenas', 0.05, 1, DIM), (55.2, None, 0, 1, ''),
    (57.0, 'car_back', 0.0, 1, WARM), (58.2, 'car_front', 0.0, 1, WARM), (59.4, 'splash', 2.45, 1, POOL), (61.2, 'shake', 0.6, 1, WARM), (63.0, 'dance', 0.3, 1, WARM), (64.8, 'fire_low', 3.5, 1, FIRE), (66.0, 'air', 0.5, 1, WARM), (67.2, 'skyline', 0.6, 1, WARM), (69.9, 'moon', 0.8, 1, DIM + ',fade=out:126:36'),
    (70.5, None, 0, 1, ''), (83.2, 'sun_done', 0.15, 1, 'null,fade=in:0:36')]
END = CUTS[-1][0]; TITLE = 76.2; HIT = 72.72
def part(i):
    end, shot, at, sp, fx = CUTS[i]; start = CUTS[i - 1][0] if i else 0.0; n = round(end * FPS) - round(start * FPS); p = TMP / f'{i:02d}.mp4'
    enc = ['-frames:v', n, '-r', FPS, '-c:v', 'libx264', '-preset', 'veryfast' if DRAFT else 'fast', '-crf', 22 if DRAFT else 12, '-pix_fmt', 'yuv420p', '-video_track_timescale', 60000, p]; size = f'scale={W}:{H}:flags=lanczos'
    if shot is None: ff('-f', 'lavfi', '-i', f'color=black:s={W}x{H}:r={FPS}', *enc)
    else: ff('-ss', at, '-i', SHOTS / f'{shot}.mp4', '-vf', f'setpts=PTS/{sp},fps={FPS},{size},{fx},{'null' if shot == 'sun_done' else 'vignette=PI/7.5'},tpad=stop_mode=clone:stop_duration=6', *enc)
    return p

# ------------------------------------------------------------ words on the picture
def font(size, it=False): return ImageFont.truetype('/System/Library/Fonts/Supplemental/Baskerville.ttc', size, index=2 if it else 0)
def sub(text, y=H - BAR + 34, size=46):
    im = Image.new('RGBA', (W, H)); m = Image.new('L', (W, H)); d = ImageDraw.Draw(m); f = font(size, True); d.text(((W - f.getlength(text)) / 2, y), text, fill=255, font=f); sh = m.filter(ImageFilter.GaussianBlur(6)).point(lambda v: min(255, int(v * 1.6)))
    im.paste((0, 0, 0, 255), (0, 0), sh); im = Image.composite(Image.new('RGBA', (W, H), (246, 238, 220, 255)), im, m); return im
def place():
    """Where we are: small capitals, low on the left, over the dark hill."""
    m = Image.new('L', (W, H)); d = ImageDraw.Draw(m); f = font(40); x = 120
    for c in 'SOMEWHERE IN KENYA': d.text((x, H - BAR - 92), c, fill=255, font=f); x += f.getlength(c) + 11
    im = Image.new('RGBA', (W, H)); im.paste((0, 0, 0, 255), (0, 0), m.filter(ImageFilter.GaussianBlur(7)).point(lambda v: int(v * .8))); return Image.composite(Image.new('RGBA', (W, H), (*mod.CREAM, 255)), im, m)
def card():
    """The name of the game, where to find it, and who made it, each with its own way in."""
    sh = Image.new('RGBA', (W, H), (10, 4, 2, 0)); g = np.clip((np.arange(H) / H - .56) / .30, 0, 1); g = g * g * (3 - 2 * g) * .90; sh.putalpha(Image.fromarray(np.repeat((g * 255).astype(np.uint8)[:, None], W, 1)))
    a = Image.new('RGBA', (W, H)); w, r = mod.words(960); x, y = (W - 960) // 2, 706
    for mk, c in [(r, mod.RUST), (w, mod.CREAM)]: f = Image.new('L', (W, H)); f.paste(mk, (x, y)); a = Image.composite(Image.new('RGBA', (W, H), (*c, 255)), a, f)
    def line(text, yy, size, space, col):
        b = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(b); f = font(size); wide = sum(f.getlength(c) for c in text) + size * space * (len(text) - 1); xx = (W - wide) / 2
        for c in text: d.text((xx, yy), c, fill=(*col, 255), font=f); xx += f.getlength(c) + size * space
        return b
    low = y + w.height; print('title ends at', low); return sh, a, line('OUT NOW ON ITCH.IO', low + 30, 36, 0.24, mod.CREAM), line('MAC  ·  WINDOWS  ·  A GAME BY GOMOBI STUDIO', low + 88, 24, 0.30, (214, 190, 150))
WORDS = [('“Listen.”', 3.30, 4.75), ('“He has come back.”', 7.15, 8.8), ('“This is the king.”', 63.15, 64.7)]
_sun = None
def _one(q):
    i, raw = q; import make_cover as C
    global _sun
    if _sun is None: k = np.frombuffer((TMP / 'sun0.rgb').read_bytes(), np.uint8).reshape(H, W, 3); _sun = C.paint(k)[1:]
    a = C.paint(np.frombuffer(raw, np.uint8).reshape(H, W, 3), *_sun)[0]; im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); e = min(i / 760, 1); k = 0.045 * e; return im.resize((W, H), Image.BICUBIC, box=(W * k * .56, H * k * .42, W * (1 - k * .44), H * (1 - k * .58))).tobytes()
def sunrise(first=0, out='sun_done.mp4'):
    """The closing shot, coloured like the cover, slowly coming nearer."""
    from multiprocessing import Pool
    sys.path.insert(0, str(HERE)); src = SHOTS / 'sun_roar.mp4'; ff('-i', src, '-frames:v', 1, '-f', 'rawvideo', '-pix_fmt', 'rgb24', TMP / 'sun0.rgb')
    rd = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', str(src), '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], stdout=subprocess.PIPE)
    wr = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', '60', '-i', '-', '-c:v', 'libx264', '-preset', 'fast', '-crf', '12', '-pix_fmt', 'yuv420p', str(SHOTS / out)], stdin=subprocess.PIPE)
    def frames():
        i = 0
        while len(b := rd.stdout.read(W * H * 3)) == W * H * 3: 
            if i >= first: yield i, b
            i += 1
    with Pool(6) as p:
        for b in p.imap(_one, frames(), chunksize=4): wr.stdin.write(b)
    wr.stdin.close(); wr.wait()
def enough():
    t = 0.0
    for end, shot, at, sp, _ in CUTS:
        if shot:
            has = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(SHOTS / f'{shot}.mp4')], capture_output=True, text=True).stdout or 0)
            if at + (end - t) * sp > has + 0.01: print(f'TOO SHORT {shot}: needs {at + (end - t) * sp:.2f}, has {has:.2f}')
        t = end
def picture():
    enough()
    ps = [TMP / f'{i:02d}.mp4' for i in range(len(CUTS))]
    if 'titles' not in sys.argv[4:] or not all(p.exists() for p in ps):      # 'titles': the cuts are made, only the words changed
        with ThreadPoolExecutor(3) as ex: ps = list(ex.map(part, range(len(CUTS))))
    (TMP / 'list.txt').write_text(''.join(f"file '{p.name}'\n" for p in ps)); ov = []
    for i, (t, a, b) in enumerate(WORDS): sub(t).save(TMP / f's{i}.png'); ov.append((TMP / f's{i}.png', a, b, 0.25, 0.3))
    if 'kenya' in sys.argv[4:]: place().save(TMP / 'k.png'); ov.append((TMP / 'k.png', 10.7, 14.25, 0.7, 0.7))
    for i, im in enumerate(card()): im.save(TMP / f'c{i}.png'); ov.append((TMP / f'c{i}.png', TITLE + [-0.9, 0, 1.5, 2.6][i], END - 0.1, [1.2, 0.35, 0.8, 0.8][i], 0.8))
    cmd = ['-f', 'concat', '-safe', 0, '-i', TMP / 'list.txt']; slide = f"{BAR}*min(1,max(0,(t-{TITLE - 1.4})/1.4))"; fc = f"color=black:s={W}x{BAR}:r={FPS}:d={END},split[b0][b1];[0:v][b0]overlay=0:'-({slide})':format=auto[a0];[a0][b1]overlay=0:'{H - BAR}+({slide})':format=auto[v0];"
    for i, (p, a, b, fi, fo) in enumerate(ov):
        cmd += ['-loop', 1, '-t', END, '-r', FPS, '-i', p]; fc += f'[{i + 1}:v]format=rgba,fade=in:st={a}:d={fi}:alpha=1,fade=out:st={b - fo}:d={fo}:alpha=1[o{i}];[v{i}][o{i}]overlay=0:0:enable=\'between(t,{a},{b})\':format=auto[v{i + 1}];'
    fc += f'[v{len(ov)}]fade=out:st={END - 0.9}:d=0.85,format=yuv420p[v]'
    ff(*cmd, '-filter_complex', fc, '-map', '[v]', '-t', END, '-c:v', 'libx264', '-preset', 'veryfast' if DRAFT else 'medium', '-crf', 24 if DRAFT else 17, '-r', FPS, '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', TMP / 'picture.mp4')

# ------------------------------------------------------------ the sound
NEW = dict(narr='xGQUQKg1v1Qj6h7PWGxr', elder='rnBcL8qXpvR7qa9RYHoA', music='ckdAGDLCzKsEf50D5Cui', boom='MrD9XDQFerILV5FXfsF5', boom2='l6pfNavj5ZCB5n97N7R1', rise='GAUBjD84lgb4yZuKfapb', herd='AmjIy9wH4A4JOpsd7ZZp')
_got = {}
def load(n):
    if n not in _got:
        f = SND / (NEW[n] + '.mp3') if n in NEW else GAME / 'audio' / n
        _got[n] = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', str(f), '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)
    return _got[n]
N = int(END * SR); music, voice, fx = (np.zeros((N, 2), np.float32) for _ in range(3))
def lay(bus, n, at, gain=0.0, a=0.0, b=None, fi=0.01, fo=0.03, rate=1.0, pan=0.0):
    x = load(n)[int(a * SR):None if b is None else int(b * SR)]
    if rate != 1.0: k = np.arange(0, len(x) - 1, rate); j = k.astype(int); x = x[j] + (x[j + 1] - x[j]) * (k - j)[:, None].astype(np.float32)
    x = x.copy() * 10 ** (gain / 20); e = min(int(fi * SR), len(x)); x[:e] *= np.linspace(0, 1, e)[:, None]; e = min(int(fo * SR), len(x)); x[len(x) - e:] *= np.linspace(1, 0, e)[:, None]; x *= np.array([min(1, 1 - pan), min(1, 1 + pan)], np.float32); i = int(at * SR); x = x[:max(N - i, 0)]; bus[i:i + len(x)] += x
def echo(x, secs=2.2, wet=0.25, dark=2500, seed=1):      # a wide open space around a sound
    r = np.random.default_rng(seed); n = int(secs * SR); h = r.normal(0, 1, (n, 2)) * np.exp(-6.9 * np.arange(n) / n)[:, None]; F = np.fft.rfft(h, axis=0); f = np.fft.rfftfreq(n, 1 / SR); F *= (1 / (1 + (f / dark) ** 2) * (f > 90))[:, None]; h = np.fft.irfft(F, n, axis=0); h /= np.sqrt((h ** 2).sum(0)); m = len(x) + n
    return (x + wet * np.fft.irfft(np.fft.rfft(x, m, axis=0) * np.fft.rfft(h, m, axis=0), m, axis=0)[:len(x)]).astype(np.float32)
SAY = [(0.20, 2.14, 10.3), (3.16, 4.60, 12.9), (5.0, 6.44, 14.8), (6.84, 8.66, 16.7), (9.16, 11.3, 19.8), (11.72, 14.1, 23.0), (15.14, 17.5, 33.4), (17.7, 20.6, 37.9), (21.44, 25.3, 46.3), (25.64, 28.3, 51.2), (28.78, 30.52, 55.5), (30.6, 33.0, 60.4), (33.40, 35.8, 66.6), (36.98, 39.0, 70.3)]
def sound():
    global music, voice, fx
    for a, b, t in SAY: lay(voice, 'narr', t, 0, a, b, 0.02, 0.08)
    v = voice.copy(); voice[:] = echo(v, 1.2, 0.08, 4000)
    old = np.zeros_like(voice); lay(old, 'elder', 3.3, 3, 0.34, 1.6); lay(old, 'elder', 7.15, 3, 2.86, 4.1); lay(old, 'elder', 63.15, 3, 5.2, 7.12); voice += echo(old, 1.0, 0.08, 3500, 2)
    # the music, cut on its own bars: the quiet part between the drums is left out
    lay(music, 'music', 0.0, 0, 0.0, 26.40, 0.01, 0.35); lay(music, 'music', 26.40 - 0.03, 0, 38.37, 78.3, 0.02, 1.2); lay(music, 'music', HIT - 0.85, 2, 80.07, None, 0.02, 0.5)
    amb = np.zeros_like(fx); lay(amb, 'night.mp3', 0.0, -13, 20, 29.4, 0.8, 0.5); lay(amb, 'ambient.wav', 9.5, -17, 10, 27.2, 1.0, 0.4); lay(amb, 'night.mp3', 50.6, -10, 60, 64.8, 0.4, 0.3); lay(amb, 'night.mp3', 66.0, -14, 80, 85.0, 0.6, 0.8); fx += amb
    far = np.zeros_like(fx); lay(far, 'roar2.wav', 4.75, -9, rate=0.94); lay(far, 'roar3.wav', 62.0, -40); L = np.fft.rfft(far, axis=0); L /= (1 + (np.fft.rfftfreq(N, 1 / SR) / 900) ** 2)[:, None]; fx += echo(np.fft.irfft(L, N, axis=0).astype(np.float32), 3.5, 0.9, 1200, 3)
    lay(fx, 'rise', 26.4 - 4.95, 2, fo=0.02); lay(fx, 'boom', 9.45, -9); lay(fx, 'boom', 26.25, 0); lay(fx, 'boom2', 55.12, 0); lay(fx, 'boom', HIT - 0.12, 2); lay(fx, 'boom2', TITLE - 0.05, 1)
    for t, s in [(19.5, 1), (20.3, 3), (21.2, 2), (22.0, 4), (22.7, 5), (23.4, 6)]: lay(fx, f'step_grass{s}.wav', t, -14)
    lay(fx, 'herd', 26.35, 9, 2.0, 8.6, 0.05, 0.9); lay(fx, 'gnu.wav', 27.6, -11, pan=0.3); lay(fx, 'snarl1.wav', 32.0, -7); lay(fx, 'gnu.wav', 32.6, -9, rate=0.9)
    lay(fx, 'elephant1.wav', 34.7, -8, rate=0.95); lay(fx, 'rhino.wav', 36.1, -7); lay(fx, 'herd', 36.0, 5, 3.0, 4.9, 0.1, 0.3); lay(fx, 'growl.wav', 40.15, -3); lay(fx, 'bout.wav', 41.4, -5, 2.0, 3.8, 0.02, 0.2); lay(fx, 'snarl2.wav', 42.2, -6)
    for k in range(4): lay(fx, 'boom2', 43.15 + 0.6 * k, -8, 0, 0.5, 0.0, 0.2)
    lay(fx, 'whoop.wav', 51.0, -15, pan=-0.5); lay(fx, 'whoop2.wav', 52.9, -12, pan=0.5); lay(fx, 'whoop.wav', 53.8, -9, rate=1.05)
    lay(fx, 'car_engine.wav', 55.2, -9, 2.0, 5.1, 0.05, 0.3); lay(fx, 'people/scream_f1.wav', 55.9, -11, pan=0.2); lay(fx, 'people/scream_m1.wav', 57.0, -12, pan=-0.2); lay(fx, 'roar1.wav', 56.6, -9)
    lay(fx, 'splash1.wav', 58.6, -4, rate=0.7); lay(fx, 'splash3.wav', 59.1, -4, rate=0.7); lay(fx, 'shake1.wav', 59.45, -5); lay(fx, 'people/lines/ululate1.mp3', 61.2, -16, 0, 2.0, 0.05, 0.4)
    big = np.zeros_like(fx); lay(big, 'roar1.wav', HIT - 0.80, 3); lay(big, 'roar2.wav', HIT - 0.15, 1, 0.45, rate=0.92); lay(big, 'roar3.wav', HIT + 0.75, -1, 0.2, rate=0.86); fx += echo(big, 3.2, 0.35, 2200, 5)
    # room for the voices: the music and the effects step back while somebody speaks
    def level(x, s=0.12): e = np.abs(x).max(1); k = int(s * SR); return np.convolve(np.pad(e, (k, k)), np.ones(k) / k, 'same')[k:-k]
    lv = level(voice, 0.35); duck = 1 - 0.62 * np.clip(lv / 0.05, 0, 1); k = int(0.12 * SR); duck = np.convolve(np.pad(duck, (k, k), 'edge'), np.ones(k) / k, 'same')[k:-k].astype(np.float32)[:, None]
    voice *= 10 ** (VOICE / 20); mix = music * MUSIC * duck + fx * (0.45 + 0.55 * duck) + voice; mix[-int(0.9 * SR):] *= np.linspace(1, 0, int(0.9 * SR))[:, None]
    raw = TMP / 'mix.f32'; mix.astype(np.float32).tofile(raw); wav = TMP / 'sound.wav'
    r = subprocess.run(['ffmpeg', '-hide_banner', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', str(raw), '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; I = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', r)[-1]); print('mix', I, 'LUFS')
    ff('-f', 'f32le', '-ar', SR, '-ac', 2, '-i', raw, '-af', f'volume={-13.6 - I}dB,alimiter=limit=0.80:attack=4:release=90:level=false', wav)
    for n, b in [('voice', voice), ('rest', mix - voice)]:
        print(n, ' '.join('%d:%.0f' % (t, 20 * np.log10(np.sqrt((b[int(t * SR):int((t + 1) * SR)] ** 2).mean()) + 1e-6)) for t in range(int(END))))
VOICE = 4.0; MUSIC = 0.8
if __name__ == '__main__':
    if 'sunrise' in sys.argv[4:]: a = sys.argv[5:]; sunrise(*([int(a[0]), a[1]] if a else [])); sys.exit()
    if 'sound' not in sys.argv[4:]: picture()
    sound(); ff('-i', TMP / 'picture.mp4', '-i', TMP / 'sound.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-shortest', OUT)
