"""The itch.io cover and posters: pictures shot in the game (poster_shots.gd), graded, with the game's own wordmark set on them.
   python3 build_tools/make_posters.py <folder with the shots> <folder for the results> [p1 p2 p3 cover pages]"""
import re, sys, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
from scipy import ndimage as nd
SRC, OUT = map(pathlib.Path, sys.argv[1:3]); WHAT = sys.argv[3:] or ['p1', 'p2', 'p3', 'cover', 'pages']
LOGO = pathlib.Path(__file__).parent.parent / 'logo'; CREAM = (244, 233, 206); RUST = (190, 78, 38)

# ---- the wordmark, drawn from its own outlines so that it is sharp at any size
def outlines():
    d = re.findall(r' d="([^"]+)"', (LOGO / 'words.svg').read_text()); loops = []
    for path in d:
        t = re.findall(r'[MLHVQCZz]|-?\d*\.?\d+', path); i = 0; cmd = 'M'; p = np.zeros(2); cur = []
        def num(n):
            nonlocal i
            v = [float(x) for x in t[i:i + n]]; i += n; return np.array(v)
        while i < len(t):
            if t[i].isalpha(): cmd = t[i]; i += 1
            if cmd in 'Zz':
                if cur: loops.append(np.array(cur)); cur = []
                continue
            if cmd == 'M':
                if cur: loops.append(np.array(cur))
                p = num(2); cur = [p]; cmd = 'L'
            elif cmd == 'L': p = num(2); cur.append(p)
            elif cmd == 'H': p = np.array([num(1)[0], p[1]]); cur.append(p)
            elif cmd == 'V': p = np.array([p[0], num(1)[0]]); cur.append(p)
            elif cmd == 'Q':
                a, b = num(2), num(2); cur += [(1 - u) ** 2 * p + 2 * u * (1 - u) * a + u * u * b for u in np.linspace(0, 1, 13)[1:]]; p = b
            elif cmd == 'C':
                a, b, c = num(2), num(2), num(2); cur += [(1 - u) ** 3 * p + 3 * u * (1 - u) ** 2 * a + 3 * u * u * (1 - u) * b + u ** 3 * c for u in np.linspace(0, 1, 17)[1:]]; p = c
        if cur: loops.append(np.array(cur))
    return loops
LOOPS = outlines()
def words(width, rules=True):
    """White on clear; the rust rules beside SURVIVAL come back as a second mask."""
    al = np.concatenate(LOOPS); lo, hi = al.min(0), al.max(0); k = width / (hi[0] - lo[0]); q = 4; h = round((hi[1] - lo[1]) * k); big = Image.new('1', (width * q, h * q))
    for l in LOOPS:
        m = Image.new('1', big.size); ImageDraw.Draw(m).polygon([tuple(x) for x in (l - lo) * k * q], fill=1); big = ImageChops.logical_xor(big, m)
    big = big.convert('L'); low = np.concatenate([l for l in LOOPS if l[:, 1].min() > lo[1] + (hi[1] - lo[1]) * 0.55]); a, b = low.min(0), low.max(0); r = Image.new('L', big.size); d = ImageDraw.Draw(r)
    if rules:
        y = (a[1] + b[1]) / 2 - lo[1]; t = (hi[1] - lo[1]) * 0.028; gap = (hi[0] - lo[0]) * 0.045
        for x0, x1 in [(0, a[0] - lo[0] - gap), (b[0] - lo[0] + gap, hi[0] - lo[0])]: d.rectangle([x0 * k * q, (y - t) * k * q, x1 * k * q, (y + t) * k * q], fill=255)
    return big.resize((width, h), Image.LANCZOS), r.resize((width, h), Image.LANCZOS)
def tint(im, mask, at, col, alpha=1.0):
    full = Image.new('L', im.size); full.paste(mask, at); full = full.point(lambda v: int(v * alpha)); im.paste(Image.new('RGB', im.size, col), (0, 0), full); return full
def title(im, width, y, shade=0.6, blur=0.02, x=None, rules=True, col=CREAM, rust=RUST):
    w, r = words(width, rules); x = (im.width - width) // 2 if x is None else x; both = Image.new('L', im.size); both.paste(ImageChops.lighter(w, r), (x, y))
    if shade:
        soft = both.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(width * blur)); near = both.filter(ImageFilter.GaussianBlur(width * 0.004))
        im.paste(Image.new('RGB', im.size, (14, 8, 4)), (0, 0), ImageChops.lighter(soft.point(lambda v: int(min(v * 1.5, 255) * shade)), near.point(lambda v: int(v * shade * 0.8))))
    tint(im, r, (x, y), rust); tint(im, w, (x, y), col); return y + w.height
def small(im, text, y, size, space=0.32, col=CREAM, alpha=0.85):
    f = None
    for p in ['/System/Library/Fonts/Supplemental/Baskerville.ttc', '/System/Library/Fonts/Supplemental/Georgia.ttf']:
        if f is None and pathlib.Path(p).exists(): f = ImageFont.truetype(p, size)
    m = Image.new('L', im.size); d = ImageDraw.Draw(m); wide = sum(f.getlength(c) for c in text) + size * space * (len(text) - 1); x = (im.width - wide) / 2
    for c in text: d.text((x, y), c, fill=255, font=f); x += f.getlength(c) + size * space
    im.paste(Image.new('RGB', im.size, (10, 6, 4)), (0, 0), m.filter(ImageFilter.GaussianBlur(size * 0.25)).point(lambda v: int(v * 0.7))); im.paste(Image.new('RGB', im.size, col), (0, 0), m.point(lambda v: int(v * alpha)))

# ---- grading, on 0..1 pictures
def load(n): return np.asarray(Image.open(SRC / (n + '.png')).convert('RGB'), np.float32) / 255
def back(a): return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
def size(a, w, h): return np.stack([np.asarray(Image.fromarray(a[..., c]).resize((w, h), Image.LANCZOS)) for c in range(3)], -1)
def lum(a): return a[..., :1] * 0.299 + a[..., 1:2] * 0.587 + a[..., 2:3] * 0.114
def sat(a, k): l = lum(a); return l + (a - l) * k
def curve(a, black=0.02, white=0.92, s=0.25): x = np.clip((a - black) / (white - black), 0, 1); return x + s * (x * x * (3 - 2 * x) - x)
def ramp(h, y0, y1): y = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]; t = np.clip((y - y0) / (y1 - y0), 0, 1); return t * t * (3 - 2 * t)
def mix(a, col, k): return a + (np.array(col, np.float32) / 255 - a) * k
def screen(a, b): return 1 - (1 - a) * (1 - b)
def bloom(a, at=0.75, k=0.35, r=0.02):
    hot = np.clip(a - at, 0, 1) / (1 - at); s = a.shape[1] * r; return screen(a, k * np.stack([nd.gaussian_filter(hot[..., c], s) for c in range(3)], -1))
def corners(a, k=0.35, r=0.55):
    h, w = a.shape[:2]; y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j].astype(np.float32); d = np.sqrt(x * x + y * y); t = np.clip((d - r) / (1.42 - r), 0, 1)[..., None]; return a * (1 - k * t * t * (3 - 2 * t))
def grain(a, k=0.012): return a + np.random.default_rng(3).normal(0, k, a.shape[:2])[..., None].astype(np.float32)
def crisp(a, k=0.35, r=1.4): return a + k * (a - np.stack([nd.gaussian_filter(a[..., c], r) for c in range(3)], -1))
def heal(a, polys, lower=(), keep=()):
    """Strands of the mane that stick through the roof of the open mouth, painted over with the dark around them."""
    m = Image.new('L', (a.shape[1], a.shape[0])); d = ImageDraw.Draw(m)
    for p in polys: d.polygon(p, fill=1)
    for p in lower: d.polygon(p, fill=2)
    for p, v in keep: d.polygon(p, fill=v)      # 0: a tooth, leave it; 3: small teeth, only the strongest gold goes
    m = np.asarray(m); r = np.maximum(a[..., 0], 0.02); gb = a[..., 1] - a[..., 2]; gold = gb / r; bad = (m == 1) & (gb > 0.025) & (gold > 0.15) | (m == 3) & (gb > 0.03) & (gold > 0.30) | (m == 2) & (gb > 0.08) & (a[..., 2] < 0.5); bad = nd.binary_dilation(bad, iterations=4) & (nd.binary_dilation(m > 0, iterations=3))
    ys, xs = np.where(bad); y0, y1, x0, x1 = ys.min() - 60, ys.max() + 60, xs.min() - 60, xs.max() + 60; b = a[y0:y1, x0:x1].copy(); k = bad[y0:y1, x0:x1]; l = lum(b)[..., 0]
    good = (~k) & (l < 0.30) & (np.asarray(m)[y0:y1, x0:x1] > 0); f = np.zeros_like(b); w = np.zeros(k.shape, np.float32)
    for s in [3, 7, 14, 28, 60]:      # the nearest dark that will do, from fine to coarse
        g = nd.gaussian_filter(good.astype(np.float32), s); v = np.stack([nd.gaussian_filter(b[..., c] * good, s) for c in range(3)], -1) / np.maximum(g, 1e-4)[..., None]; t = np.clip(g * 6, 0, 1) * (1 - w); f += v * t[..., None]; w += t
    f /= np.maximum(w, 1e-3)[..., None]; e = nd.gaussian_filter(k.astype(np.float32), 1.5)[..., None]; e = np.maximum(e, k[..., None]); a[y0:y1, x0:x1] = b * (1 - e) + f * e; return a
def off(p, x, y): return [(a + x, b + y) for a, b in p]

def rim(a, polys):
    """The bare orange inside of the lids, seen only this close: back to the dark rim a lion's eye has."""
    m = Image.new('L', (a.shape[1], a.shape[0])); d = ImageDraw.Draw(m)
    for p in polys: d.polygon(p, fill=255)
    m = np.asarray(m.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255; gold = (a[..., 1] - a[..., 2]) / np.maximum(a[..., 0], 0.02); t = np.clip((gold - 0.25) / 0.10, 0, 1) * m; t = nd.gaussian_filter(nd.maximum_filter(t, 3), 0.8)[..., None]
    return a * (1 - t) + np.array([0.085, 0.032, 0.02], np.float32) * t
def eye(p, x, y): return [(a / 4 + x, b / 4 + y) for a, b in p]

def p1():
    a = heal(load('f_p1'), [off([(125, 228), (222, 190), (275, 160), (335, 140), (420, 140), (530, 195), (532, 300), (515, 455), (400, 440), (100, 430), (100, 300)], 1100, 1250)], [off([(150, 580), (200, 595), (195, 640), (150, 640)], 1100, 1250), off([(218, 605), (310, 605), (310, 640), (218, 640)], 1100, 1250)],
             [(off([(212, 292), (218, 205), (232, 178), (282, 160), (278, 190), (238, 296)], 1100, 1250), 0), (off([(300, 135), (330, 112), (400, 105), (530, 135), (520, 180), (425, 172), (330, 172)], 1100, 1250), 3)])
    a = rim(a, [eye([(56, 86), (205, 146), (163, 240), (207, 337), (238, 286), (500, 288), (672, 282), (705, 385), (640, 402), (130, 452), (56, 360)], 1020, 860), eye([(632, 122), (690, 165), (690, 228), (658, 216)], 1020, 860), eye([(708, 156), (805, 200), (805, 264), (716, 212)], 1020, 860),
                eye([(180, 392), (250, 304), (452, 332), (525, 346), (400, 424), (190, 396)], 1620, 900), eye([(505, 448), (565, 452), (560, 485), (500, 485)], 1620, 900)])
    a = crisp(size(a, 1600, 2400)); a = curve(a, 0.03, 0.88, 0.30); a = sat(a, 1.0)
    h = 2400; a = a * (1 - 0.20 * (1 - ramp(h, 0.0, 0.42))); a = screen(a, np.array([0.30, 0.13, 0.03], np.float32) * np.exp(-((np.linspace(0, 1, h, dtype=np.float32)[:, None, None] - 0.60) / 0.16) ** 2) * 0.55)
    a = bloom(a, 0.72, 0.25); a = mix(a, (20, 9, 5), ramp(h, 0.68, 0.99) * 0.93); a = corners(a, 0.38); im = back(grain(a))
    y = title(im, 1360, 1905, 0.45); small(im, 'GOMOBI PRODUCTIONS', 2300, 34); im.save(OUT / 'poster_1_the_roar.png')
def p2():
    a = load('f_p2_0'); t = np.clip(1 - (np.arange(130, dtype=np.float32) - 95) / 35, 0, 1)[None, :, None]; y = 3440; a[y:, :130] = a[y:, :130] * (1 - t) + a[y:, 260:130:-1] * t      # one toe of his in the corner
    a = crisp(size(a, 1600, 2400)); a = curve(a, 0.03, 0.88, 0.35); a = sat(a, 1.10); h = 2400
    a = mix(a, (232, 140, 62), (ramp(h, 0.0, 0.34) * (1 - ramp(h, 0.55, 0.95))) * 0.16); a = a * (1 - 0.30 * (1 - ramp(h, 0.0, 0.40))); a = bloom(a, 0.75, 0.22)
    a = mix(a, (30, 13, 6), ramp(h, 0.86, 1.0) * 0.88); a = corners(a, 0.34); im = back(grain(a))
    title(im, 1330, 205, 0.42); small(im, 'GOMOBI PRODUCTIONS', 2305, 34); im.save(OUT / 'poster_2_eye_to_eye.png')
def p3():
    b = load('f_p3'); n = b.shape[0]; l = lum(b)[..., 0]; sky = np.stack([nd.median_filter(b[::8, ::8, c], 19) for c in range(3)], -1); sky = np.stack([np.asarray(Image.fromarray(sky[..., c]).resize((b.shape[1], n), Image.BICUBIC)) for c in range(3)], -1)
    # through such a long lens the stars come out as discs: the same stars, drawn small
    lab, k = nd.label(nd.binary_dilation((l - lum(sky)[..., 0] > 0.035) & (np.arange(n)[:, None] < n * 0.71), iterations=6)); y = np.arange(n)[:, None]; dots = []
    for i, s in enumerate(nd.find_objects(lab)):
        hh, ww = s[0].stop - s[0].start, s[1].stop - s[1].start
        if max(hh, ww) < 110 and s[0].stop < n * 0.44: dots.append((s[0].start + hh / 2, s[1].start + ww / 2, float(l[s].max()))); m = nd.gaussian_filter((lab[s] == i + 1).astype(np.float32), 1)[..., None]; b[s] = np.where(lab[s][..., None] == i + 1, sky[s], b[s])
    for cx, cy, low in [(1372, 2498, 10), (2272, 2498, 14)]:      # two more, half behind the hill: the sky just beside them goes over them
        yy, xx = np.mgrid[-26:27, -26:27]; t = np.clip((25 - np.hypot(yy, xx)) / 4, 0, 1)[..., None]; t[yy > low] = 0; q = b[cy - 26:cy + 27, cx - 26:cx + 27]; q[:] = q * (1 - t) + b[cy - 26:cy + 27, cx + 28:cx + 81] * t
    print('stars', len(dots)); a = size(b, 1600, 2400); g = np.zeros(a.shape[:2], np.float32); q = 1600 / b.shape[1]
    for yy, xx, v in dots: g[int(yy * q), int(xx * q)] = v
    g = nd.gaussian_filter(g, 2.0) * 25 * 1.0 + nd.gaussian_filter(g, 9) * 90; a = np.clip(a, 0, 1); h = 2400
    a = curve(a, 0.0, 0.80, 0.25); a = a * np.array([0.98, 0.93, 1.10], np.float32); warm = np.clip((lum(a) - 0.62) / 0.3, 0, 1); a = a * (1 - warm) + a * np.array([1.06, 0.97, 0.74], np.float32) * warm
    a = screen(a, np.clip(g, 0, 0.95)[..., None] * np.array([1.0, 0.95, 0.88], np.float32)); a = bloom(a, 0.55, 0.42, 0.055); a = mix(a, (5, 5, 14), ramp(h, 0.70, 0.80) * 0.8); a = corners(a, 0.45, 0.6); im = back(grain(a, 0.014))
    title(im, 1120, 1850, 0.0); small(im, 'GOMOBI PRODUCTIONS', 2300, 32, alpha=0.7); im.save(OUT / 'poster_3_the_pride.png')
def cover(which='calm', name='cover'):
    a = load('f_cover_' + which)
    if which == 'roar': a = heal(a, [off([(80, 180), (190, 158), (250, 135), (300, 105), (365, 118), (430, 165), (425, 285), (400, 335), (250, 345), (100, 335), (75, 240)], 1180, 600)], [off([(128, 412), (170, 420), (165, 456), (128, 456)], 1180, 600), off([(182, 438), (245, 438), (245, 466), (182, 466)], 1180, 600)], [(off([(180, 215), (188, 160), (225, 145), (222, 175), (200, 218)], 1180, 600), 0)])
    a = crisp(size(a, 1260, 1000), 0.45); a = curve(a, 0.03, 0.86, 0.34); a = sat(a, 1.02); h = 1000
    a = a * (1 - 0.25 * (1 - ramp(h, 0.0, 0.35))); a = bloom(a, 0.72, 0.22); a = mix(a, (20, 9, 5), ramp(h, 0.56, 0.84) * 0.95); a = corners(a, 0.40, 0.5); im = back(grain(a, 0.008))
    title(im, 1130, 698, 0.5); im.save(OUT / (name + '@2x.png')); im.resize((630, 500), Image.LANCZOS).filter(ImageFilter.UnsharpMask(0.8, 60, 0)).save(OUT / (name + '.png'))
def pages():
    """The page screenshots: straight from the game, only brought down to 1920 x 1080. Two and four are the player's own screen."""
    for i, (n, name) in enumerate([('f_chase_1', 'the_hunt'), ('s_hunt_02', 'on_its_heels'), ('s_water_0', 'waterhole'), ('s_rival_0', 'rival_pride'), ('s_den_0', 'the_den'), ('f_p3w', 'under_the_moon')]):
        im = Image.open(SRC / (n + '.png')).convert('RGB'); im = im if im.size == (1920, 1080) else im.resize((1920, 1080), Image.LANCZOS).filter(ImageFilter.UnsharpMask(0.8, 40, 0)); im.save(OUT / ('screenshot_%d_%s.png' % (i + 1, name)))
for w in WHAT:
    if w.startswith('cover_'): cover(w[6:], w)
    else: globals()[w]()
    print('made', w)
