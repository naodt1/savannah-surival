import subprocess, sys, os
from PIL import Image
T = "/private/tmp/claude-501/s/696967691189/scratchpad/ppl/"; here = os.path.dirname(os.path.abspath(__file__))
def shot(k, lobe, t, yaw, pitch, h, W, H):
	subprocess.run([T + "view", T + "v.raw", str(W), str(H), str(k), str(lobe), *map(str, t), str(yaw), str(pitch), str(h)], check=True); return Image.frombytes("RGB", (W, H), open(T + "v.raw", "rb").read())
def sheet(name, views):
	ims = [shot(*v) for v in views]; w = sum(i.width for i in ims); o = Image.new("RGB", (w, max(i.height for i in ims))); x = 0
	for i in ims: o.paste(i, (x, 0)); x += i.width
	o.save(T + name + ".png")
subprocess.run(["clang++", "-O3", "-ffast-math", "-std=c++17", "-march=native", here + "/view.cpp", "-o", T + "view"], check=True)
k = int(sys.argv[2]) if len(sys.argv) > 2 else 0; lb = float(sys.argv[3]) if len(sys.argv) > 3 else 0
hc = [168.3, 155.0, 125.4][k]; H = [180, 166, 136][k]; hs = [1, .945, .905][k]
for w in sys.argv[1].split(","):
	if w == "body": sheet("body", [(k, lb, (0, H * .5, 0), y, 0, H * 1.08, 560, 1000) for y in (0, 50, 90, 180)])
	if w == "head": sheet("head", [(k, lb, (0, hc - 2, 1), y, 0, 31 * hs, 640, 760) for y in (0, 40, 90)])
	if w == "face": sheet("face", [(k, lb, (0, hc - 3, 4), y, p, 19 * hs, 800, 800) for y, p in ((0, 0), (32, 5))])
	if w == "hand": sheet("hand", [(k, lb, ([36.5, 33, 25][k], [84, 77, 61][k], 2), y, 0, 27, 560, 760) for y in (-90, 0, 90, 180)])
	if w == "foot": sheet("foot", [(k, lb, (9.5, 8, 5), y, p, 34, 620, 560) for y, p in ((0, 25), (90, 5), (-90, 5), (20, 80))])
	if w == "torso": sheet("torso", [(k, lb, (0, H * .72, 0), y, 0, H * .46, 620, 760) for y in (0, 45, 180)])
