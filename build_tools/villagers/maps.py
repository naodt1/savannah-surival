# raw maps -> png.   maps.py workdir people/
import sys, numpy as np
from PIL import Image
P, O = sys.argv[1] + "/", sys.argv[2] + "/"
for n in ["man", "woman", "child"]:
	for k in "an":
		a = np.fromfile(f"{P}{n}_{k}.raw", "u1"); s = int((a.size // 4) ** 0.5); im = Image.fromarray(a.reshape(s, s, 4), "RGBA"); r = 1024
		if k == "n" or r < s: im = Image.merge("RGBA", [c.resize((r, r), Image.LANCZOS) for c in im.split()])
		im.save(f"{O}{n}_{'skin' if k == 'a' else 'relief'}.png", optimize=True)
