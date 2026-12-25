# python3 pics.py name mesh[,mesh] "x,y,z,yaw,pitch,height,W,H" ... [wire]
import subprocess, sys
from PIL import Image
T = "/private/tmp/claude-501/s/696967691189/scratchpad/ppl/"
def pic(name, files, views, wire=0):
	ims = []
	for q in views:
		x, y, z, a, p, h, W, H = q; subprocess.run([T + "tri", T + "t.raw", str(int(W)), str(int(H)), *map(str, (x, y, z, a, p, h)), str(wire), *files], check=True); ims.append(Image.frombytes("RGB", (int(W), int(H)), open(T + "t.raw", "rb").read()))
	o = Image.new("RGB", (sum(i.width for i in ims), max(i.height for i in ims))); x = 0
	for i in ims: o.paste(i, (x, 0)); x += i.width
	o.save(T + name + ".png")
if __name__ == "__main__":
	pic(sys.argv[1], [T + f + ".bin" for f in sys.argv[2].split(",")], [tuple(map(float, a.split(","))) for a in sys.argv[3:] if "," in a], int(sys.argv[-1] == "wire"))
