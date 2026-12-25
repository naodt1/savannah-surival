"""The itch.io cover and the picture for the trailer: the lion before the rising sun (trailer.gd, scene still_sun), coloured, with the wordmark.
   python3 build_tools/make_cover.py <folder with sun_cover.png and sun_wide.png> <folder for the results>"""
import sys, types, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
from scipy import ndimage as nd
SRC, OUT = map(pathlib.Path, sys.argv[1:3]); HERE = pathlib.Path(__file__).parent
P = types.ModuleType('posters'); P.__file__ = str(HERE / 'make_posters.py'); t = (HERE / 'make_posters.py').read_text(); old = sys.argv; sys.argv = ['x', '.', '.', '-']; exec(t[:t.index('for w in WHAT')], P.__dict__); sys.argv = old
def ss(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def ramp(d, stops): return np.stack([np.interp(d, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], -1).astype(np.float32)
def paint(name, sun=None, mid=None):
    a = (np.asarray(Image.open(SRC / name).convert('RGB')) if isinstance(name, str) else name).astype(np.float32) / 255; h, w = a.shape[:2]; lum = a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11; sat = (a.max(-1) - a.min(-1)) / np.maximum(a.max(-1), .01)
    if sun is None:
        white = nd.gaussian_filter((lum > .97).astype(np.float32), 6) > .9; lab, n = nd.label(white); big = 1 + np.argmax(nd.sum(white, lab, range(1, n + 1))); yy, xx = np.where(lab == big); top = yy.min(); cx = float(xx[yy < top + 4].mean()); r = float(xx.max() - cx); cy = top + r; sun = (cx, cy, r)
    cx, cy, r = sun
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32); d = np.hypot(X - cx, Y - cy) / r; sky = ss(.40, .66, lum) * ss(.42, .26, sat); sky[d < 1.02] = np.maximum(sky, ss(.35, .8, lum))[d < 1.02]
    col = ramp(d, [(0, (1, .94, .70)), (.93, (1, .90, .60)), (.975, (1, .85, .50)), (1.02, (1, .72, .30)), (1.12, (1, .64, .23)), (1.6, (.93, .44, .13)), (2.6, (.74, .24, .09)), (4.0, (.42, .11, .08)), (6.0, (.24, .06, .07))]); soft = nd.gaussian_filter(lum, 3); mid = float(np.median(soft[(sky > .9) & (d > 1.3)])) if mid is None else mid; wave = 1 + ss(1.25, 1.9, d) * (np.clip(1 + (soft - mid) * 1.3, .8, 1.25) - 1); col *= wave[..., None]
    land = np.clip((a - .02) * np.array([.86, .60, .46], np.float32), 0, 1) ** 1.12; land *= (.50 + .50 * ss(.22, .5, lum))[..., None]; near = np.exp(-((d - .6) / .9) ** 2)[..., None]; land = land * (.75 + .5 * near) + np.array([.10, .035, .01], np.float32) * near * .6
    out = land * (1 - sky[..., None]) + col * sky[..., None]; glow = nd.gaussian_filter(np.where((d < 1.0) & (sky > .5), 1.0, 0).astype(np.float32), r * .30)[..., None]; out = 1 - (1 - np.clip(out, 0, 1)) * (1 - glow * np.array([.30, .15, .04], np.float32) * (1 - .55 * (1 - sky[..., None])))
    return out, sun, mid
def finish(a, size): im = Image.fromarray((np.clip(P.crisp(np.clip(a, 0, 1).astype(np.float32), .3, 1.6), 0, 1) * 255).astype(np.uint8)); return im.resize(size, Image.LANCZOS)
def foot(a, y0, y1, k=.9): h = a.shape[0]; y = np.linspace(0, 1, h)[:, None, None]; m = ss(y0, y1, y) * k; return a * (1 - m) + np.array([.045, .016, .010]) * m
if __name__ == '__main__':
    OUT.mkdir(exist_ok=True, parents=True)
    a = paint('sun_cover.png')[0]; im = finish(foot(a, .56, .86, .88), (1260, 1000)); P.title(im, 1130, 676, .55); im.save(OUT / 'cover@2x.png'); im.resize((630, 500), Image.LANCZOS).save(OUT / 'cover.png')
    a = paint('sun_wide.png')[0]; im = finish(foot(a, .58, .90, .85), (1920, 1080)); P.title(im, 1080, 740, .55); im.save(OUT / 'trailer_picture.png'); print('made')
