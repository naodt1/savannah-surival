"""The background of the itch.io page in the colours of the cover. It ends in one plain dark colour, so that a long page goes on below it.
   python3 build_tools/make_background.py <folder with back.png> <folder for the results>"""
import sys, pathlib
import numpy as np
from PIL import Image
from scipy import ndimage as nd
SRC, OUT = map(pathlib.Path, sys.argv[1:3]); TOP = 240; END = np.array([0x14, 0x08, 0x05], np.float32) / 255
def ss(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def ramp(d, stops): return np.stack([np.interp(d, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], -1).astype(np.float32)
a = np.asarray(Image.open(SRC / 'back.png').convert('RGB')).astype(np.float32) / 255; h, w = a.shape[:2]
lum = a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11; sat = (a.max(-1) - a.min(-1)) / np.maximum(a.max(-1), .01)
lab, n = nd.label((lum > .46) & (sat < .56)); core = lab == lab[4, w // 2]                      # the sky is what hangs together from the top ...
low = np.array([np.max(np.nonzero(core[:, x])[0]) for x in range(w)]); low = nd.maximum_filter1d(low, 260); size = nd.sum(np.ones_like(lab), lab, range(1, n + 1)); boxes = nd.find_objects(lab)
for i, b in enumerate(boxes):                                                                    # ... and what shows between the legs
    if size[i] > 250 and b[0].stop < low[b[1]].max() + 6 and sat[lab == i + 1].mean() < .50: core = core | (lab == i + 1)
sky = nd.binary_dilation(core, iterations=2) * ss(.24, .56, lum) * ss(.72, .52, sat); sky = np.maximum(sky, nd.binary_erosion(core, iterations=2)).astype(np.float32)
ridge = np.array([np.max(np.nonzero(core[:, x])[0]) for x in range(w)]); horizon = float(np.median(ridge[int(w * .4):int(w * .6)]))
Y, X = np.mgrid[0:h, 0:w].astype(np.float32); r = w * .118; cx, cy = w * .5, horizon - r * .55; d = np.hypot(X - cx, Y - cy) / r
col = ramp(d, [(0, (1, .94, .70)), (.95, (1, .90, .60)), (.98, (1, .85, .50)), (1.01, (1, .70, .28)), (1.15, (1, .61, .21)), (1.7, (.95, .45, .13)), (2.5, (.80, .28, .09)), (3.6, (.52, .15, .08)), (5.2, (.28, .07, .07))])
soft = nd.gaussian_filter(lum, 4); col *= (1 + ss(1.2, 1.9, d) * (np.clip(1 + (soft - np.median(soft[core])) * 1.6, .82, 1.22) - 1))[..., None]      # the clouds stay
land = np.clip((a - .02) * np.array([.62, .36, .25], np.float32), 0, 1) ** 1.18
out = land * (1 - sky[..., None]) + col * sky[..., None]
glow = nd.gaussian_filter(((d < 1) & (sky > .5)).astype(np.float32), r * .3)[..., None]; out = 1 - (1 - np.clip(out, 0, 1)) * (1 - glow * np.array([.30, .15, .04], np.float32) * (1 - .55 * (1 - sky[..., None])))
m = ss(horizon / h + .02, .97, np.linspace(0, 1, h, dtype=np.float32))[:, None, None]; out = out * (1 - m) + END * m
out += np.random.default_rng(1).normal(0, .0035, (h, w, 1)).astype(np.float32) * (1 - m)                                             # no bands in the sky
im = Image.fromarray((np.clip(out[TOP:], 0, 1) * 255 + .5).astype(np.uint8)); OUT.mkdir(parents=True, exist_ok=True)
im.save(OUT / 'page-background.jpg', quality=90, subsampling=0, optimize=True); print('made', im.size, (OUT / 'page-background.jpg').stat().st_size // 1024, 'KB, ends in', np.asarray(im)[-1, w // 2])
