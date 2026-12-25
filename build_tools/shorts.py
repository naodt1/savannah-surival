"""Cuts the short upright videos from the shots of shorts.gd, with the sound tools of trailer.py.
   python3 build_tools/shorts.py <folder with the shots> <folder with the recordings> <folder for the videos> <1-5> [draft] [sound]"""
import sys, subprocess, pathlib, re, types
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
SHOTS, SND, DIR = map(pathlib.Path, sys.argv[1:4]); WHICH = int(sys.argv[4]); DRAFT = 'draft' in sys.argv; HERE = pathlib.Path(__file__).parent
NAMES = {1: '1-the-hunt', 2: '2-which-lion-are-you', 3: '3-protect-your-family', 4: '4-the-safari-car', 5: '5-five-things-to-do'}
OUT = DIR / (NAMES[WHICH] + '.mp4'); T = types.ModuleType('trailer'); T.__file__ = str(HERE / 'trailer.py'); keep = sys.argv; sys.argv = ['x', str(SHOTS), str(SND), str(OUT)]; exec(compile((HERE / 'trailer.py').read_text(), 'trailer.py', 'exec'), T.__dict__); sys.argv = keep
W, H, FPS, SR, TMP, ff, lay, echo = 1080, 1920, 30, T.SR, T.TMP, T.ff, T.lay, T.echo
T.NEW.update(n1='rPtGV7BhzSeWCirN1U4y', n2='mp0p9EpOy9dTx7eQWIRH', n3='nySivdOC8zjKANGKcqlg', n4='Ezldx5959pKqeJJWlNh6', n5='K27SwXRD5i210jdjrspI')
WARM, NIGHT = T.WARM, 'eq=contrast=1.05:saturation=0.95:gamma=1.22'; FIRE = T.FIRE; PALE = 'eq=contrast=1.12:saturation=1.10:gamma=0.90'
DUSK = 'colorchannelmixer=rr=.42:rg=.16:rb=.10:gr=.12:gg=.46:gb=.14:br=.10:bg=.24:bb=.62,eq=contrast=1.16:saturation=0.85:gamma=0.98'
SUN = "curves=r='0/0 .45/.60 1/1':g='0/0 .45/.33 .8/.66 1/.93':b='0/.01 .45/.12 .8/.26 1/.62',eq=contrast=1.06"
def face(z=1.5, x=.70, y=.40): return f'crop={int(W / z) // 2 * 2}:{int(H / z) // 2 * 2}:{int((W - W / z) * x)}:{int((H - H / z) * y)},scale={W}:{H}:flags=lanczos,'
LAST = 4.6
def film():
    """Cuts (end, shot, first second used, speed, filters), captions (words, from, to, size), the voice (recording, from, to, at), the drop of the music, and the other sounds."""
    if WHICH == 1:
        cuts = [(2.5, 'stalk_front', 0.3, 1, WARM), (4.5, 'herd_look', 0.4, 1, WARM), (6.2, 'stalk_back', 0.1, 1, WARM), (7.9, 'chase_side', 0.9, 1, WARM), (9.6, 'chase_front', 0.9, 1, WARM), (12.7, 'pounce', 1.65, 1, WARM)]
        caps = [('He has not eaten\nin three days.', 0, 2.4), ('They have not\nseen him.', 2.6, 4.4), ('Yet.', 4.9, 6.1, 130), ('Now they have.', 6.3, 7.9, 112), ('Hunt like a lion.', 10.9, 12.65, 104)]
        say = [('n1', 0.08, 2.3, 0.2), ('n1', 2.92, 4.35, 2.7), ('n1', 5.14, 5.9, 4.95, 9), ('n1', 6.92, 8.1, 6.25, 2), ('n1', 9.06, 10.72, 11.0), ('n1', 10.76, 12.3, 15.3)]
        def fx(b, end):
            lay(b, 'ambient.wav', 0, -15, 10, 16.4, 0.2, 0.3); lay(b, 'rise', 6.2 - 4.95, 0, fo=0.02); lay(b, 'boom', 6.05, 0); lay(b, 'herd', 6.15, 9, 2.0, 8.3, 0.05, 0.6); lay(b, 'gnu.wav', 7.9, -9, pan=0.2); lay(b, 'snarl1.wav', 10.5, -5); lay(b, 'gnu.wav', 10.9, -9, rate=0.9)
            for t, s in [(0.6, 1), (1.3, 3), (2.0, 2), (4.8, 4), (5.4, 5)]: lay(b, f'step_grass{s}.wav', t, -13)
        return cuts, caps, say, 6.2, fx
    if WHICH == 2:
        k = ['kind_0', 'kind_1', 'kind_2', 'kind_3']; g = [WARM, PALE, WARM, WARM]
        cuts = [(0.8 * (i + 1), k[i], 0.2, 1, face(1.35, .85) + g[i]) for i in range(4)] + [(6.6, k[0], 0.4, 1, WARM), (10.0, k[1], 0.4, 1, PALE), (14.4, k[2], 0.0, 0.95, WARM), (18.0, k[3], 0.4, 1, WARM)] + [(18.0 + 0.6 * (i + 1), k[i], 2.4, 1, face(1.6, .82) + g[i]) for i in range(4)]
        caps = [('Four lions.', 0, 1.6, 124), ('You may only\nbe one.', 1.7, 3.15), ('THE BLACK MANE', 3.35, 6.5, 88), ('\nLionesses look twice.', 4.75, 6.5, 72), ('THE WHITE', 6.75, 9.9, 88), ('\nRare, and he knows it.', 7.8, 9.9, 72), ('THE GREY', 10.15, 14.3, 88), ('\nNever trust the quiet ones.', 12.3, 14.3, 66), ('THE DARK BROWN', 14.6, 17.9, 88), ('\nBorn looking dangerous.', 16.2, 17.9, 72), ('Which one\nare you?', 18.9, 20.35, 124)]
        say = [('n2', 0.15, 3.12, 0.1), ('n2', 3.76, 7.05, 3.3), ('n2', 7.68, 10.98, 6.7), ('n2', 11.17, 15.5, 10.1), ('n2', 15.73, 19.12, 14.5), ('n2', 20.21, 22.4, 18.1)]
        def fx(b, end):
            lay(b, 'ambient.wav', 0, -16, 10, 31, 0.2, 0.3)
            for i in range(4): lay(b, 'boom2', 0.8 * i - 0.05 * (i > 0), -8, 0, 0.7, 0, 0.3); lay(b, 'boom2', 18.0 + 0.6 * i - 0.05, -8, 0, 0.5, 0, 0.2)
            for t in (3.2, 6.6, 10.0, 14.4): lay(b, 'boom', t - 0.12, -7)
            lay(b, 'growl.wav', 5.9, -13); lay(b, 'breath_out1.wav', 9.3, -8); lay(b, 'growl.wav', 17.0, -9, rate=0.85)
        return cuts, caps, say, 3.2, fx
    if WHICH == 3:
        cuts = [(2.1, 'pride_rest', 0.5, 1, WARM), (5.0, 'cub', 0.05, 1, WARM), (7.9, 'hyenas', 0.3, 1, NIGHT), (10.7, 'hyena_front', 0.4, 1, NIGHT), (14.5, 'rival_roar', 0.2, 1, DUSK)]
        caps = [('These are\nyour cubs.', 0, 2.0, 116), ('You left them alone.', 2.2, 3.7, 92), ('Only for a minute.', 3.75, 4.95, 92), ('The hyenas\nnoticed.', 5.9, 7.8, 116), ('So did you.', 9.8, 10.65, 124), ('Protect\nyour family.', 13.0, 14.45, 116)]
        say = [('n3', 0.23, 1.8, 0.15), ('n3', 2.28, 5.34, 2.05), ('n3', 5.99, 7.62, 5.85), ('n3', 8.58, 9.45, 9.75, 4), ('n3', 10.12, 11.6, 12.95)]
        def fx(b, end):
            lay(b, 'ambient.wav', 0, -13, 10, 15.1, 0.2, 0.2); lay(b, 'call.wav', 0.9, -14); lay(b, 'night.mp3', 4.95, -9, 60, 69.7, 0.1, 0.2); lay(b, 'boom', 4.9, -3); lay(b, 'whoop.wav', 5.2, -13, pan=-0.5); lay(b, 'whoop2.wav', 7.3, -9, pan=0.5); lay(b, 'whoop.wav', 8.4, -7, rate=1.05); lay(b, 'rise', 10.7 - 4.95, -2, fo=0.02); lay(b, 'boom', 10.55, 1)
            big = np.zeros_like(b); lay(big, 'roar1.wav', 10.72, 2); lay(big, 'roar2.wav', 11.2, -3, 0.3, rate=0.92); b += echo(big, 2.6, 0.3, 2200, 5)
        return cuts, caps, say, 10.7, fx
    if WHICH == 4:
        cuts = [(3.4, 'n_car_calm', 0.4, 1, WARM), (7.0, 'n_car_photo', 0.3, 1, WARM), (9.4, 'kind_0', 0.8, 1, face(1.45, .85) + WARM), (11.8, 'n_car_back', 0.3, 1, WARM), (14.3, 'n_car_front', 0.4, 1, WARM), (17.4, 'n_hello', 0.0, 1, WARM)]
        caps = [('The safari car.', 0, 1.65, 112), ('A curious animal.', 1.75, 3.3, 104), ('It lives on dust…', 3.5, 5.0, 100), ('…and photographs.', 5.05, 6.9, 100), ('When it meets\na lion, it becomes…', 7.35, 9.35), ('very, very fast.', 9.55, 11.7, 116), ('He only wanted\nto say hello.', 14.9, 17.3)]
        say = [('n4', 0.085, 3.4, 0.1), ('n4', 3.57, 7.0, 3.5), ('n4', 7.5, 9.75, 7.3), ('n4', 10.15, 11.95, 9.55, 2), ('n4', 13.5, 15.3, 14.95)]
        def fx(b, end):
            lay(b, 'ambient.wav', 0, -12, 10, 32, 0.2, 0.3); lay(b, 'car_engine.wav', 0, -15, 0.5, 4.0, 0.1, 0.6)
            for t in (4.0, 4.7, 5.6, 5.9, 6.6): lay(b, 'camera_shutter.wav', t, -8, pan=(t * 7 % 1) - .5)
            lay(b, 'growl.wav', 7.1, -8); lay(b, 'boom2', 6.95, -5); lay(b, 'boom', 9.28, -1); lay(b, 'car_engine.wav', 9.4, -8, 2.0, 7.0, 0.05, 0.4, rate=1.15); lay(b, 'people/scream_f1.wav', 9.9, -10, pan=0.2); lay(b, 'people/scream_m1.wav', 11.7, -9, pan=-0.2); lay(b, 'people/scream_f2.wav', 12.7, -10, pan=0.3); lay(b, 'roar1.wav', 10.9, -9)
        return cuts, caps, say, 9.4, fx
    cuts = [(3.4, 'stalk_front', 0.0, 1, WARM), (4.8, 'splash', 2.2, 1, WARM), (6.3, 'shake', 0.5, 1, WARM), (11.0, 'elephant', 0.7, 1, WARM), (14.6, 'fire_low', 0.3, 1, FIRE), (17.3, 'dance', 0.3, 1, WARM), (21.7, 'skyline', 0.1, 1, 'eq=contrast=1.12:saturation=1.2:gamma=1.38')]
    caps = [('5 things to do today\nif you are a lion', 0, 3.3, 96), ('1', 3.45, 6.25, 170), ('\n\nGo for a swim', 4.2, 6.25, 88), ('2', 6.35, 10.95, 170), ('\n\nAnnoy an elephant', 7.1, 9.4, 88), ('\n\nRegret it', 9.5, 10.95, 88), ('3', 11.05, 14.55, 170), ('\n\nListen to people\ngossip about you', 11.9, 14.55, 80), ('4', 14.65, 17.25, 170), ('\n\nWatch the\nneighbours dance', 15.3, 17.25, 80), ('5', 17.35, 21.6, 170), ('\n\nLook at the city', 18.5, 20.1, 88), ('\n\nAnd go home', 20.2, 21.6, 88)]
    say = [('n5', 0.35, 3.75, 0.05), ('n5', 3.97, 6.1, 3.45), ('n5', 6.53, 9.25, 6.4), ('n5', 9.41, 10.45, 9.5), ('n5', 10.86, 14.1, 11.1), ('n5', 14.58, 17.1, 14.7, 1), ('n5', 17.26, 19.7, 17.4, 1), ('n5', 19.81, 20.8, 20.25, 5)]
    def fx(b, end):
        lay(b, 'ambient.wav', 0, -14, 10, 21.2, 0.2, 0.3); lay(b, 'night.mp3', 11.0, -9, 20, 23.8, 0.1, 0.2); lay(b, 'ambient.wav', 14.6, -14, 40, 52, 0.1, 0.3)
        for t in (3.4, 6.3, 11.0, 14.6, 17.3): lay(b, 'boom2', t - 0.05, -7, 0, 0.8, 0, 0.3)
        lay(b, 'splash1.wav', 3.9, -4, rate=0.8); lay(b, 'splash3.wav', 4.3, -5, rate=0.8); lay(b, 'shake1.wav', 4.85, -5); lay(b, 'elephant1.wav', 8.9, -7, rate=0.95); lay(b, 'people/murmur.wav', 11.0, -16, 0, 3.5, 0.2, 0.3); lay(b, 'people/lines/ululate1.mp3', 14.8, -14, 0, 2.4, 0.05, 0.4)
    return cuts, caps, say, 3.4, fx
CUTS, CAPS, SAY, DROP, NOISE = film(); BODY = CUTS[-1][0]; END = BODY + LAST; CUTS.append((END, 'sun_roar', 1.5, 1, SUN)); HIT = BODY + 0.85
def part(i):
    end, shot, at, sp, fx = CUTS[i]; start = CUTS[i - 1][0] if i else 0.0; n = round(end * FPS) - round(start * FPS); p = TMP / f'{i:02d}.mp4'
    ff('-ss', at, '-i', SHOTS / f'v_{shot}.mp4', '-vf', f'setpts=PTS/{sp},fps={FPS},scale={W}:{H}:flags=lanczos,{fx},tpad=stop_mode=clone:stop_duration=6', '-frames:v', n, '-r', FPS, '-c:v', 'libx264', '-preset', 'veryfast' if DRAFT else 'fast', '-crf', 24 if DRAFT else 13, '-pix_fmt', 'yuv420p', '-video_track_timescale', 60000, p); return p
def bold(size): return T.ImageFont.truetype('/System/Library/Fonts/Supplemental/Baskerville.ttc', size, index=1)
def caption(text, size=100, top=330):
    """Words in the sky, clear of what TikTok lays over a video: its top bar, its buttons on the right and its text below."""
    m = Image.new('L', (W, H)); d = ImageDraw.Draw(m); y = top
    for line in text.split('\n'):
        if not line: y += 78 if text.startswith('\n\n') else 104; continue
        s = size
        while bold(s).getlength(line) > 850: s -= 2
        f = bold(s); d.text(((W - f.getlength(line)) / 2, y), line, fill=255, font=f, stroke_width=1, stroke_fill=255); y += s * 1.12
    a = np.clip(np.asarray(m.filter(ImageFilter.GaussianBlur(16)), np.float32) * 1.5 + np.asarray(m.filter(ImageFilter.GaussianBlur(5)), np.float32) * 1.0, 0, 235).astype(np.uint8); im = Image.new('RGBA', (W, H), (8, 4, 2, 0)); im.putalpha(Image.fromarray(a)); return Image.composite(Image.new('RGBA', (W, H), (255, 248, 230, 255)), im, m)
def card():
    y = np.arange(H) / H; g = np.clip((y - .50) / .12, 0, 1); g = g * g * (3 - 2 * g) * .72; sh = Image.new('RGBA', (W, H), (10, 4, 2, 0)); sh.putalpha(Image.fromarray(np.repeat((g * 255).astype(np.uint8)[:, None], W, 1)))
    a = Image.new('RGBA', (W, H)); w, r = T.mod.words(800); x, top = (W - 800) // 2, 1130
    for mk, c in [(r, T.mod.RUST), (w, T.mod.CREAM)]: f = Image.new('L', (W, H)); f.paste(mk, (x, top)); a = Image.composite(Image.new('RGBA', (W, H), (*c, 255)), a, f)
    low = top + w.height; b = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(b)
    for text, yy, s, sp, col in [('FREE ON ITCH.IO', low + 34, 50, .14, T.mod.CREAM), ('MAC & WINDOWS', low + 108, 34, .2, (222, 198, 158))]:
        f = bold(s); xx = (W - sum(f.getlength(c) for c in text) - s * sp * (len(text) - 1)) / 2
        for c in text: d.text((xx, yy), c, fill=(*col, 255), font=f); xx += f.getlength(c) + s * sp
    print('card ends at', low + 150); return sh, a, b
def picture():
    t = 0.0
    for end, shot, at, sp, _ in CUTS:
        has = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(SHOTS / f'v_{shot}.mp4')], capture_output=True, text=True).stdout or 0)
        if at + (end - t) * sp > has + 0.02: print(f'TOO SHORT {shot}: needs {at + (end - t) * sp:.2f}, has {has:.2f}')
        t = end
    with ThreadPoolExecutor(3) as ex: ps = list(ex.map(part, range(len(CUTS))))
    (TMP / 'list.txt').write_text(''.join(f"file '{p.name}'\n" for p in ps)); ov = []
    for i, c in enumerate(CAPS): caption(c[0], c[3] if len(c) > 3 else 100).save(TMP / f's{i}.png'); ov.append((TMP / f's{i}.png', c[1], c[2], 0.0 if c[1] == 0 else 0.10, 0.10))
    for i, im in enumerate(card()): im.save(TMP / f'c{i}.png'); ov.append((TMP / f'c{i}.png', BODY + [0.0, 0.85, 1.9][i], END, [0.6, 0.15, 0.5][i], 0))
    cmd = ['-f', 'concat', '-safe', 0, '-i', TMP / 'list.txt']; g = '[0:v]null[v0];'
    for i, (p, a, b, fi, fo) in enumerate(ov):
        cmd += ['-loop', 1, '-t', f'{b - a:.3f}', '-r', FPS, '-i', p]; fade = (f',fade=in:st=0:d={fi}:alpha=1' if fi else '') + (f',fade=out:st={b - a - fo:.3f}:d={fo}:alpha=1' if fo else '')
        g += f"[{i + 1}:v]format=rgba{fade},setpts=PTS+{a}/TB[o{i}];[v{i}][o{i}]overlay=0:0:eof_action=pass:enable='between(t,{a},{b})':format=auto[v{i + 1}];"
    ff(*cmd, '-filter_complex', g + f'[v{len(ov)}]fade=out:st={END - 0.35}:d=0.33,format=yuv420p[v]', '-map', '[v]', '-t', END, '-c:v', 'libx264', '-preset', 'veryfast' if DRAFT else 'medium', '-crf', 25 if DRAFT else 18, '-r', FPS, '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', TMP / 'picture.mp4')
def sound():
    T.END = END; T.N = N = int(END * SR); music, voice, fx = (np.zeros((N, 2), np.float32) for _ in range(3))
    for n, a, b, t, *g in SAY: lay(voice, n, t, g[0] if g else 0, a, b, 0.02, 0.06)
    voice = echo(voice, 1.0, 0.06, 4000)
    if WHICH == 4: lay(music, 'music_calm1.mp3', 0.0, -9, 4, 10.9, 0.2, 0.1); lay(music, 'music', DROP - 0.03, 0, 38.37, 38.37 + BODY - DROP - 3.05, 0.02, 0.12)
    else: lay(music, 'music', 0.0, 3, 38.37 - DROP, 38.37, 0.05, 0.03); lay(music, 'music', DROP - 0.03, 0, 38.37, 38.37 + BODY - DROP + 0.2, 0.02, 0.5)
    lay(music, 'music', HIT - 0.85, 2, 80.07, None, 0.02, 0.4); NOISE(fx, END)
    big = np.zeros_like(fx); lay(big, 'roar1.wav', HIT - 0.35, 3); lay(big, 'roar2.wav', HIT + 0.2, 0, 0.45, rate=0.92); lay(fx, 'boom', HIT - 0.12, 1); fx += echo(big, 3.0, 0.32, 2200, 5)
    e = np.abs(voice).max(1); k = int(.35 * SR); lv = np.convolve(np.pad(e, (k, k)), np.ones(k) / k, 'same')[k:-k]; duck = 1 - .74 * np.clip(lv / .04, 0, 1); k = int(.12 * SR); duck = np.convolve(np.pad(duck, (k, k), 'edge'), np.ones(k) / k, 'same')[k:-k].astype(np.float32)[:, None]
    voice *= 10 ** ((T.VOICE + 1.5) / 20); rest = music * T.MUSIC * (.68 if WHICH == 5 else 1) * duck + fx * (.2 + .8 * duck); mix = rest + voice; mix[-int(.5 * SR):] *= np.linspace(1, 0, int(.5 * SR))[:, None]; raw = TMP / 'mix.f32'; mix.astype(np.float32).tofile(raw)
    r = subprocess.run(['ffmpeg', '-hide_banner', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', str(raw), '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr; I = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', r)[-1])
    ff('-f', 'f32le', '-ar', SR, '-ac', 2, '-i', raw, '-af', f'volume={-13.6 - I}dB,alimiter=limit=0.80:attack=4:release=90:level=false', TMP / 'sound.wav')
    db = lambda x: 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-6); print(OUT.name, 'mix', I, 'voice over the rest:', ' '.join(f'{db(voice[int(t * SR):int((t + b - a) * SR)]) - db(rest[int(t * SR):int((t + b - a) * SR)]):.0f}' for _, a, b, t, *_ in SAY), 'dB')
if 'sound' not in sys.argv: picture()
sound(); ff('-i', TMP / 'picture.mp4', '-i', TMP / 'sound.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-shortest', OUT)
