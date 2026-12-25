"""Paints the close-up textures of the land: straw litter, crumbly soil, cracked clay, trodden mud, river sand, and the leaf sprays.
Ground files hold R tone (0.5 = the plain colour), G height, B and A the slope in x and z. All of them repeat without a seam."""
import numpy as np, sys, os
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree
from concurrent.futures import ProcessPoolExecutor
N = 1024; OUT = 'world/tex/'
def blur(a, s): return gaussian_filter(a, s, mode='wrap')
def noise(r, cells, octaves=4, n=N):
    out = np.zeros((n, n)); amp = 1.0
    for o in range(octaves):
        c = cells * 2 ** o
        if c > n // 2: break
        g = r.standard_normal((n, n)); out += amp * (lambda b: b / b.std())(blur(g, n / c / 2.6)); amp *= 0.55
    out -= out.min(); return out / out.max()
def save(name, tone, h, steep, contrast=0.17):
    tone = (tone - tone.mean()) / tone.std() * contrast + 0.5
    h = (h - h.min()) / (h.max() - h.min()); hx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * steep; hy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * steep
    im = np.stack([tone, h, hx * 0.5 + 0.5, hy * 0.5 + 0.5], -1); Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA').save(OUT + name + '.png')
def shade(h, s=6): return h - blur(h, s)          # what lies deeper than its surroundings is darker
def stamp(h, tone, x, y, rad, top, col, squash, ang, flat=0.0):
    R = int(rad * 1.3) + 2; yy, xx = np.mgrid[-R:R + 1, -R:R + 1].astype(float); c, s = np.cos(ang), np.sin(ang); u = (xx * c + yy * s) / rad; v = (-xx * s + yy * c) / (rad * squash)
    th = np.arctan2(v, u); lump = 1 + 0.07 * np.sin(2 * th + ang * 7) + 0.05 * np.sin(3 * th + ang * 11) + 0.035 * np.sin(5 * th + ang * 3); d = (u * u + v * v) / lump ** 2; z = np.sqrt(np.clip(1 - d, 0, 1)); iy = (np.arange(-R, R + 1) + int(y)) % N; ix = (np.arange(-R, R + 1) + int(x)) % N; g = np.ix_(iy, ix)
    new = h[g] * 0.45 + top * z; on = (z > 0.06) & (new > h[g]); h[g] = np.where(on, new, h[g]); tone[g] = np.where(on, col + 0.10 * z, tone[g])
def strokes(r, n, lo, hi, wlo, whi, tlo, thi, tone, h, field=None, base=0.3, rise=0.5, bend=0.35):
    K = 2; T = Image.fromarray((np.clip(tone, 0, 1) * 255).astype(np.uint8)).resize((N * K, N * K)); H = Image.fromarray((np.clip(h, 0, 1) * 255).astype(np.uint8)).resize((N * K, N * K)); dt, dh = ImageDraw.Draw(T), ImageDraw.Draw(H)
    for i in range(n):
        x, y = r.random(2) * N * K; L = r.uniform(lo, hi) * K; a = r.random() * 6.283 if field is None else field[int(y / K) % N, int(x / K) % N] * 9.0 + r.normal(0, 0.75); b = r.normal(0, bend); w = r.uniform(wlo, whi) * K; t = r.uniform(tlo, thi); z = base + rise * i / n + r.uniform(0, 0.12)
        q = np.linspace(0, 1, 7); ang = a + b * (q - 0.5) * 2; px = x + np.concatenate([[0], np.cumsum(np.cos(ang[:-1]) * L / 6)]); py = y + np.concatenate([[0], np.cumsum(np.sin(ang[:-1]) * L / 6)])
        for ox in {0, N * K if px.min() < 12 else 0, -N * K if px.max() > N * K - 12 else 0}:
            for oy in {0, N * K if py.min() < 12 else 0, -N * K if py.max() > N * K - 12 else 0}:
                P = list(zip(px + ox, py + oy)); dt.line([(u + 3, v + 4) for u, v in P], fill=int(255 * 0.13), width=int(w + 2))
                for k in range(6): f = 1 - 0.22 * abs(k / 5 - 0.4); wk = max(1, int(round(w * (1 - 0.55 * (k / 5) ** 2)))); dt.line(P[k:k + 2], fill=int(255 * min(t * f, 1)), width=wk); dh.line(P[k:k + 2], fill=int(255 * min(z, 1)), width=wk)
                if w > 5: dt.line([(u - 0.8, v - 0.8) for u, v in P[:5]], fill=int(255 * min(t * 1.22, 1)), width=1)
    return np.asarray(T.resize((N, N), Image.LANCZOS)) / 255.0, np.asarray(H.resize((N, N), Image.LANCZOS)) / 255.0
def crumbs(r, n, lo, hi, h, tone, stones=0, slo=5, shi=14):
    for i in range(n): rad = lo + (hi - lo) * r.random() ** 3; stamp(h, tone, *(r.random(2) * N), rad, 0.028 * rad ** 0.9, r.uniform(0.34, 0.56), r.uniform(0.65, 1), r.random() * 6.28)
    for i in range(stones): rad = slo + (shi - slo) * r.random() ** 2.5; stamp(h, tone, *(r.random(2) * N), rad, 0.034 * rad ** 0.9, r.choice([0.30, 0.46, 0.62, 0.74]) + r.uniform(-0.05, 0.05), r.uniform(0.55, 0.95), r.random() * 6.28)
def straw():
    r = np.random.default_rng(1); f = noise(r, 3, 2); h = 0.18 * noise(r, 24); t = 0.12 + 0.16 * noise(r, 60)
    t, h = strokes(r, 5200, 30, 120, 0.8, 2.2, 0.26, 0.62, t, h, f, 0.18, 0.3); t, h = strokes(r, 3300, 60, 210, 1.1, 2.9, 0.42, 0.98, t, h, f, 0.45, 0.42); save('straw', t + 0.35 * shade(h, 9), blur(h, 0.7), 1.5, 0.19)
def soil():
    r = np.random.default_rng(2); h = 0.5 * noise(r, 7, 5); t = 0.40 + 0.12 * noise(r, 9, 5); crumbs(r, 15000, 1.2, 9, h, t, 130, 4, 13); h /= h.max(); t, h = strokes(r, 260, 14, 80, 0.8, 1.9, 0.55, 0.95, t, h, None, 0.55, 0.1); save('soil', t + 1.5 * shade(h, 5) + 0.9 * shade(h, 22) + 0.10 * noise(r, 5, 3), h, 3.8, 0.17)
def cells(r, n, warp):
    p = r.random((n, 2)) * N; tiled = np.concatenate([p + [a * N, b * N] for a in (-1, 0, 1) for b in (-1, 0, 1)]); yy, xx = np.mgrid[0:N, 0:N].astype(float); wx, wy = (noise(r, 10, 4) - 0.5) * warp, (noise(r, 10, 4) - 0.5) * warp
    d, i = cKDTree(tiled).query(np.stack([xx + wx, yy + wy], -1).reshape(-1, 2), k=2); a, b = tiled[i[:, 0]], tiled[i[:, 1]]; q = np.stack([xx + wx, yy + wy], -1).reshape(-1, 2)
    e = np.abs(((q - (a + b) / 2) * (b - a)).sum(1)) / np.linalg.norm(b - a, axis=1); return e.reshape(N, N), (i[:, 0] % n).reshape(N, N)
def clay():
    r = np.random.default_rng(3); e, i = cells(r, 62, 70); e2, i2 = cells(r, 420, 40); wide = 1.6 + 5.0 * noise(r, 5, 3); gap = np.clip(e / wide, 0, 1.4); fine = np.clip(e2 / 1.5, 0, 1); some = noise(r, 6, 2) > 0.47
    plate = r.uniform(0, 1, 62)[i]; curl = np.exp(-e / 16.0) * 0.16; h = np.clip(gap, 0, 1) ** 0.6 * (0.62 + 0.10 * plate) + curl * (gap >= 1) + 0.05 * noise(r, 40, 4); h = np.where(some, h - 0.10 * (1 - fine), h)
    t = 0.45 + 0.13 * plate + 0.12 * noise(r, 30, 5) - 0.42 * (1 - np.clip(gap, 0, 1)) - np.where(some, 0.17 * (1 - fine), 0) + 0.25 * curl; crumbs(r, 900, 1.2, 4.5, h, t); save('clay', t + 0.4 * shade(h, 6), blur(h, 0.8), 3.0, 0.16)
def tread():
    r = np.random.default_rng(4); h = 0.45 + 0.30 * noise(r, 6, 4) + 0.05 * noise(r, 50, 3); yy, xx = np.mgrid[-46:47, -46:47].astype(float)
    for k in range(74):
        a = r.normal(0.6, 0.9); size = r.choice([0.62, 0.78, 1.0, 1.25]); c, s = np.cos(a), np.sin(a); u, v = (xx * c + yy * s) / size, (-xx * s + yy * c) / size; toe = np.zeros_like(u)
        for side in (-1, 1): vv = v - side * (7.5 + 0.10 * (u + 14)); w = 6.4 * np.sqrt(np.clip(1 - ((u + 1) / 19.0) ** 2, 0, 1)) * (1 - 0.018 * (u + 1)); toe = np.maximum(toe, 1 / (1 + np.exp(-(w - np.abs(vv)) / 0.9)) * (np.abs(u + 1) < 19))
        rim = np.exp(-((np.hypot(u / 1.25, v) - 19) / 4.5) ** 2) * 0.10; x, y = (r.random(2) * N).astype(int); g = np.ix_((np.arange(-46, 47) + y) % N, (np.arange(-46, 47) + x) % N); deep = r.uniform(0.14, 0.30); h[g] = h[g] * (1 - 0.6 * toe) + 0.6 * toe * h[g].mean() - deep * toe + rim * (1 - toe)
    h = blur(h, 1.1) + 0.012 * noise(r, 120, 3); save('tread', 0.5 + 0.9 * shade(h, 14) + 0.10 * noise(r, 14, 5), h, 4.5, 0.10)
def sand():
    r = np.random.default_rng(5); yy, xx = np.mgrid[0:N, 0:N] / N * 6.28318; w = noise(r, 4, 3) * 5.0; rip = 0.5 + 0.5 * np.sin(11 * yy + 2 * xx + w); h = 0.16 * rip ** 1.5 + 0.35 * noise(r, 5, 4); t = 0.47 + 0.05 * rip + 0.10 * noise(r, 12, 5) + 0.12 * (r.random((N, N)) - 0.5); crumbs(r, 1500, 1.2, 3.6, h, t, 170, 3, 11); save('sand', t + 0.8 * shade(h, 5), h + 0.012 * blur(r.random((N, N)), 0.6), 2.2, 0.10)
# ---------------------------------------------------------------- leaves: R tone, G which leaf, B vein and rim, A shape
def leaves():
    K = 4; Z = 512; sheet = Image.new('RGBA', (Z * 2, Z * 2), (110, 128, 0, 0)); rr = np.random.default_rng(9)
    def leaf(d, x, y, a, L, W, tone, tip=1.0, base=0.35):
        q = np.linspace(0, 1, 13); w = W * np.sin(np.pi * q ** (0.75 if base < 0.4 else 1.0)) ** 0.8 * (1 - 0.25 * q * tip); ux, uy = np.cos(a), np.sin(a); mx = x + ux * L * q; my = y + uy * L * q; up = [(mx[i] - uy * w[i], my[i] + ux * w[i]) for i in range(13)]; dn = [(mx[i] + uy * w[i], my[i] - ux * w[i]) for i in range(13)]; id = int(rr.integers(30, 255)); mid = [(mx[i], my[i]) for i in range(13)]
        d.polygon(up + dn[::-1], fill=(int(tone), id, 40, 255)); d.polygon(up + mid[::-1], fill=(int(min(tone * 1.16, 255)), id, 40, 255))
        if W > 9: d.line(mid[:12], fill=(int(min(tone * 1.42, 255)), id, 190, 255), width=max(2, int(W * 0.09)))
    def twig(d, x, y, a, L, wide, put, step, bend):
        n = max(int(L / step), 2); side = 1
        for i in range(n):
            nx, ny = x + np.cos(a) * step, y + np.sin(a) * step; d.line([(x, y), (nx, ny)], fill=(70, 0, 255, 255), width=max(int(wide * (1 - 0.7 * i / n)), 2)); x, y = nx, ny; a += rr.normal(bend, 0.10); put(d, x, y, a, side, i / n); side = -side
    for kind, (cx, cy) in enumerate([(0, 0), (1, 0), (0, 1), (1, 1)]):
        im = Image.new('RGBA', (Z * K, Z * K), (90, 0, 0, 0)); d = ImageDraw.Draw(im); C = Z * K / 2; S = K
        def ovate(d, x, y, a, s, t): L = rr.uniform(30, 44) * S * (1 - 0.35 * t); leaf(d, x, y, a + s * rr.uniform(0.6, 1.15), L, L * 0.23, rr.uniform(95, 185))
        def feather(d, x, y, a, s, t):
            b = a + s * rr.uniform(0.7, 1.2); L = rr.uniform(46, 66) * S; n = 11; ux, uy = np.cos(b), np.sin(b); d.line([(x, y), (x + ux * L, y + uy * L)], fill=(120, 40, 120, 255), width=5); tone = rr.uniform(105, 190)
            for i in range(2, n + 1):
                for q in (-1, 1): l = 13.5 * S * (1 - 0.45 * abs(i / n - 0.45)); leaf(d, x + ux * L * i / n, y + uy * L * i / n, b + q * 1.15, l, l * 0.17, tone * rr.uniform(0.88, 1.1))
        def broad(d, x, y, a, s, t): L = rr.uniform(56, 80) * S * (1 - 0.3 * t); leaf(d, x, y, a + s * rr.uniform(0.5, 1.2), L, L * 0.21, rr.uniform(85, 175))
        def narrow(d, x, y, a, s, t): L = rr.uniform(30, 46) * S * (1 - 0.3 * t); leaf(d, x, y, a + s * rr.uniform(0.35, 0.8), L, L * 0.125, rr.uniform(110, 205))
        put, count, step = [(ovate, 24, 15), (feather, 17, 27), (broad, 17, 25), (narrow, 27, 11)][kind]
        for i in range(count): a = i / count * 6.283 + rr.uniform(-0.2, 0.2); o = rr.uniform(0, 105) * S; a += rr.normal(0, 0.35); twig(d, C + np.cos(a) * o, C + np.sin(a) * o, a, min(rr.uniform(95, 160) * S, 208 * S - o), 4.2 * S, put, step * S, rr.normal(0, 0.05))
        a = np.asarray(im).astype(float); al = a[..., 3:] / 255; col = a[..., :3] * al; low = col.reshape(Z, K, Z, K, 3).mean((1, 3)); la = al.reshape(Z, K, Z, K, 1).mean((1, 3)); fill = low / np.maximum(la, 1e-3); wide = np.stack([gaussian_filter(low[..., c], 7) for c in range(3)], -1) / np.maximum(gaussian_filter(la[..., 0], 7), 1e-3)[..., None]
        fin = np.where(la > 0.05, fill, wide); cut = np.concatenate([fin, la * 255], -1); sheet.paste(Image.fromarray(np.clip(cut, 0, 255).astype(np.uint8), 'RGBA'), (cx * Z, cy * Z))
    sheet.save(OUT + 'leaves.png')
if __name__ == '__main__':
    jobs = [straw, soil, clay, tread, sand, leaves]; want = sys.argv[1:]; os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(6) as p: [f.result() for f in [p.submit(j) for j in jobs if not want or j.__name__ in want]]
