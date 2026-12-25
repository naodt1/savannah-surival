"""Draws the logo as SVG from the lion's own outline. python3 build_tools/logo.py  (then logo_png.gd makes the pictures)"""
import numpy as np, os, sys, json
from PIL import Image
from scipy import ndimage as nd
from contourpy import contour_generator
from fontTools.ttLib import TTCollection
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
R = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(R, '..', 'logo')
PAPER, INK, EARTH, OCHRE = '#e9dcbd', '#2a2016', '#a8431f', '#c98a2b'
def clean(a):
    lab, n = nd.label(a); a = lab == 1 + np.argmax(nd.sum(a, lab, range(1, n + 1)))
    return a | (nd.binary_fill_holes(a) & (nd.uniform_filter(a.astype(float), 9) > 0.5))
def take():
    """Turns the test's pictures (--hunt rivals stride) into one sheet holding exactly one full walk, ending on the raised forepaw."""
    fs = [clean(np.asarray(Image.open(f'{R}/out/h_st{k:03d}.png').convert('L')) < 128) for k in range(100)]
    best = min(range(45, 75), key=lambda p: sum(np.logical_xor(fs[k], fs[k + p]).sum() for k in range(0, 24, 4))); print('one walk is', best, 'frames; differs by', np.logical_xor(fs[5], fs[5 + best]).mean())
    # the raised paw: most outline ahead of the chest, well above the ground
    end = max(range(best, 100), key=lambda k: fs[k][300:395, 640:940].sum() - 3 * fs[k][415:440, 700:940].sum()); order = list(range(end - best + 1, end + 1)); print('ends on', end)
    W, H = 470, 220; col = 8; row = -(-best // col); sheet = Image.new('LA', (W * col, H * row), (255, 0))
    for i, k in enumerate(order):
        m = Image.fromarray((np.clip(nd.gaussian_filter(fs[k].astype(float), 1.6) * 4 - 1.5, 0, 1) * 255).astype('uint8')).resize((W, H), Image.LANCZOS); t = Image.new('LA', (W, H), (255, 0)); t.putalpha(m); sheet.paste(t, (i % col * W, i // col * H))
    sheet.save(f'{OUT}/walk.png'); Image.fromarray((~fs[end] * 255).astype('uint8')).save(f'{R}/logo_src/walk.png'); json.dump({'frames': best}, open(f'{R}/logo_src/walk.json', 'w'))
def solid(name): return clean(np.asarray(Image.open(f'{R}/logo_src/{name}.png').convert('L')) < 128)
def trace(a, soft=2.6, least=60):
    f = nd.gaussian_filter(np.pad(a, 3).astype(float), soft); out = []
    for l in contour_generator(z=f).lines(0.5):
        area = 0.5 * np.sum(l[:-1, 0] * l[1:, 1] - l[1:, 0] * l[:-1, 1])
        if abs(area) > least: out.append(l - 3)
    return out
def thin(p, tol):
    """Fewer points, same shape."""
    keep = np.zeros(len(p), bool); keep[[0, -1]] = True; st = [(0, len(p) - 1)]
    while st:
        i, j = st.pop()
        if j - i < 2: continue
        d = p[j] - p[i]; n = np.hypot(*d); q = p[i + 1:j] - p[i]
        e = np.hypot(q[:, 0], q[:, 1]) if n < 1e-9 else np.abs(d[0] * q[:, 1] - d[1] * q[:, 0]) / n
        k = int(np.argmax(e))
        if e[k] > tol: k += i + 1; keep[k] = True; st += [(i, k), (k, j)]
    return p[keep]
def path(ls, s, dx, dy, tol=0.35):
    d = ''
    for l in ls:
        h = len(l) // 2; q = np.vstack([thin(l[:h + 1], tol), thin(l[h:], tol)[1:]])[:-1] * s + [dx, dy]
        d += 'M' + 'L'.join(f'{x:.1f} {y:.1f}' for x, y in q) + 'Z'
    return d
FONT = TTCollection('/System/Library/Fonts/Supplemental/Rockwell.ttc')
FACE = next(f for f in FONT.fonts if f['name'].getDebugName(4) == 'Rockwell Bold')
SPANS = []
def word(t, width, cx, top, cap):
    """Letters set to an exact width: the size comes from the cap height, the rest is spacing."""
    gs, cm = FACE.getGlyphSet(), FACE.getBestCmap(); box = []
    for c in t:
        b = BoundsPen(gs); gs[cm[ord(c)]].draw(b); box.append(b.bounds)
    b = BoundsPen(gs); gs['H'].draw(b); s = cap / b.bounds[3]; ink = sum(q[2] - q[0] for q in box) * s
    # optical spacing: open pairs such as AV sit closer together
    tight = [{'AV': 0.35, 'VA': 0.35, 'AL': 0.9}.get(t[i:i + 2], 1.0) for i in range(len(t) - 1)]; gap = (width - ink) / sum(tight); x = cx - width / 2; d = ''
    for i, c in enumerate(t):
        p = SVGPathPen(gs, lambda v: f'{v:.1f}'); gs[cm[ord(c)]].draw(TransformPen(p, (s, 0, 0, -s, x - box[i][0] * s, top + cap))); d += p.getCommands(); SPANS.append([round(x, 1), round(x + (box[i][2] - box[i][0]) * s, 1)]); x += (box[i][2] - box[i][0]) * s + (gap * tight[i] if i < len(tight) else 0)
    return d
def rings(cx, cy, r, hx, hy, start, step, n, wob, below=None):
    """Contour lines around the lion's head, cut off at the edge of the sun."""
    d = ''
    for k in range(n):
        g = np.linspace(0, 2 * np.pi, 361); q = (start + step * k) * (1 + wob * np.sin(3 * g + k * .35) + wob * .5 * np.sin(5 * g + 1 + k * .5)); x = hx + q * np.cos(g); y = hy + q * np.sin(g)
        ok = np.hypot(x - cx, y - cy) < r - 9
        if below is not None: ok &= y < below(x) - 6
        run = []
        for i in range(361):
            if ok[i]: run.append((x[i], y[i]))
            if (not ok[i] or i == 360) and run:
                if len(run) > 6: d += 'M' + 'L'.join(f'{a:.1f} {b:.1f}' for a, b in thin(np.array(run), .15))
                run = []
    return d
SUN, SOFT = '#e6a63a', '#c4602f'
def sample(d): return [[[float(v) for v in p.split()] for p in q.split('L')] for q in d.split('M')[1:]]
DATA = {}
def emblem(cx, cy, r, rim=False):
    """A lion crossing the low sun. The contour lines of the land spread out from the sun."""
    a = solid('walk'); ys, xs = np.where(a); s = r * 1.56 / (xs.max() - xs.min()); feet = cy + r * 0.47
    ridge = lambda x: feet + r * (0.07 * ((x - cx) / r) ** 2 + 0.010 * np.sin((x - cx) / r * 5))
    dx = cx + r * 0.01 - (xs.max() + xs.min()) / 2 * s; dy = feet + r * 0.022 - ys.max() * s
    x = np.linspace(cx - r, cx + r, 400); y = ridge(x); ok = np.hypot(x - cx, y - cy) <= r; x, y = x[ok], y[ok]
    g = np.linspace(np.arctan2(y[-1] - cy, x[-1] - cx), np.arctan2(y[0] - cy, x[0] - cx), 90)
    land = 'M' + 'L'.join(f'{p:.1f} {q:.1f}' for p, q in [*thin(np.c_[x, y], .1), *np.c_[cx + r * np.cos(g), cy + r * np.sin(g)]])
    lines = ''
    for k in range(1, 4):
        xx = np.linspace(cx - r, cx + r, 300); yy = ridge(xx) + r * (0.115 * k + 0.02 * np.sin((xx - cx) / r * (3 + k) + k)); ok = np.hypot(xx - cx, yy - cy) < r * 0.93
        lines += 'M' + 'L'.join(f'{p:.1f} {q:.1f}' for p, q in thin(np.c_[xx[ok], yy[ok]], .1))
    hx, hy, hr = cx + r * 0.36, cy - r * 0.16, r * 0.46
    lps = rings(cx, cy, r * 0.985, hx, hy, hr + r * .13, r * .15, 7, .012, ridge); lion = path(trace(a), s, dx, dy); w = r * .014
    if not DATA: DATA.update(c=[cx, cy, r], sun=[hx, hy, hr], land=sample(land)[0], lines=sample(lines), rings=sample(lps), wide=w, lion=[dx, dy, a.shape[1] * s, a.shape[0] * s], step=0.0241 * 320 * s)
    ring = f'<circle cx="{cx}" cy="{cy}" r="{r - r * .012:.1f}" fill="none" stroke="{EARTH}" stroke-width="{r * .024:.1f}"/>'
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{EARTH}"/><path d="{lps}" fill="none" stroke="{SOFT}" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round"/><circle cx="{hx}" cy="{hy}" r="{hr}" fill="{SUN}"/>'
        f'<path d="{land}Z" fill="{INK}"/><path d="{lines}" fill="none" stroke="{EARTH}" stroke-width="{w:.1f}" stroke-linecap="round"/>{ring if rim else ""}<path d="{lion}" fill="{INK}" fill-rule="evenodd"/>')
def svg(name, w, h, body): open(f'{OUT}/{name}.svg', 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">{body}</svg>\n')
def name(cx, top, width, big, small, gap):
    """SAVANNAH, and under it SURVIVAL between two rules."""
    a = word('SAVANNAH', width, cx, top, big); w2 = width * 0.56; b = word('SURVIVAL', w2, cx, top + big + gap, small); y = top + big + gap + small / 2; q = small * 0.16; e = width / 2; i = w2 / 2 + small * 0.62
    return a + b, f'M{cx - e:.1f} {y - q / 2:.1f}H{cx - i:.1f}V{y + q / 2:.1f}H{cx - e:.1f}ZM{cx + i:.1f} {y - q / 2:.1f}H{cx + e:.1f}V{y + q / 2:.1f}H{cx + i:.1f}Z'
if '--take' in sys.argv: take()
for nm, col in [('logo', INK), ('logo_on_dark', PAPER)]:
    SPANS.clear(); w, rule = name(500, 722, 900, 98, 60, 44); svg(nm, 1000, 1000, emblem(500, 344, 316, col == PAPER) + f'<path d="{w}" fill="{col}"/><path d="{rule}" fill="{EARTH}"/>')
DATA.update(letters=[*SPANS], rows=[[722, 98], [864, 60]], rules=[[50, 500 - 900 * .28 - 60 * .62], [500 + 900 * .28 + 60 * .62, 950]], frames=json.load(open(f'{R}/logo_src/walk.json'))['frames'])
json.dump(DATA, open(f'{OUT}/parts.json', 'w')); svg('words', 1000, 1000, f'<path d="{w}" fill="#ffffff"/>')
w, rule = name(985, 124, 980, 107, 66, 48); svg('logo_wide', 1500, 460, emblem(230, 230, 210) + f'<path d="{w}" fill="{INK}"/><path d="{rule}" fill="{EARTH}"/>')
svg('emblem', 640, 640, emblem(320, 320, 310))
# the app icon: the same lion, larger, against the sun and without fine lines, so that it still reads when tiny
a = solid('walk'); N = 1024; ys, xs = np.where(a); s = 850 / (xs.max() - xs.min()); feet = 752; dx = 512 - (xs.max() + xs.min()) / 2 * s; dy = feet + 8 - ys.max() * s
x = np.linspace(0, N, 200); y = feet - 6 + 34 * ((x - 512) / 512) ** 2 + 5 * np.sin(x / 110); land = 'M' + 'L'.join(f'{p:.1f} {q:.1f}' for p, q in thin(np.c_[x, y], .1)) + f'L{N} {N - 226}A226 226 0 0 1 {N - 226} {N}L226 {N}A226 226 0 0 1 0 {N - 226}Z'
svg('icon', N, N, f'<rect width="{N}" height="{N}" rx="226" fill="{EARTH}"/><circle cx="640" cy="440" r="300" fill="{SUN}"/><path d="{land}" fill="{INK}"/><path d="{path(trace(a), s, dx, dy)}" fill="{INK}" fill-rule="evenodd"/>')
