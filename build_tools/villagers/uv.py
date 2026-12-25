# Blender: cuts the skin into pieces and lays them out flat.   Blender -b -P uv.py -- body.bin body.uv
import bpy, sys, numpy as np
src, dst = sys.argv[sys.argv.index("--") + 1:]
b = open(src, "rb").read(); nv, ni = np.frombuffer(b, "<i4", 2); o = 8
v = np.frombuffer(b, "<f4", nv * 3, o).reshape(-1, 3); t = np.frombuffer(b, "<i4", ni, o + nv * 24).reshape(-1, 3); lb = np.frombuffer(b[-(ni // 3) * 4:], "<i4")
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new("m"); me.from_pydata(v.tolist(), [], t.tolist()); ob = bpy.data.objects.new("m", me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
ed = {}
for i, f in enumerate(t):
	for j in range(3): ed.setdefault(tuple(sorted((int(f[j]), int(f[(j + 1) % 3])))), []).append(i)
for e in me.edges:
	a = ed[tuple(sorted(e.vertices))]; e.use_seam = len(a) != 2 or lb[a[0]] != lb[a[1]]
me.uv_layers.new(name="uv"); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.0); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT")
uv = np.zeros(ni * 2, "f4"); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 3, 2)
# more room for what people look at
S = np.ones(40); S[0] = 3.6; S[1] = 1.2; S[8] = 1.2; S[2] = 0.7; S[3] = 0.1; S[4:8] = 1.9; S[10:14] = 1.9; S[14:18] = 1.05; S[18:20] = 1.3; S[20:22] = 0.7; S[22:26] = 0.75; S[26:28] = 0.7
uv = uv * S[lb][:, None, None]; me.uv_layers[0].data.foreach_set("uv", uv.reshape(-1))
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=True, scale=True, margin=0.004, shape_method="CONCAVE"); bpy.ops.object.mode_set(mode="OBJECT")
u2 = np.zeros(ni * 2, "f4"); me.uv_layers[0].data.foreach_get("uv", u2); u2 = u2.reshape(-1, 3, 2); u2[..., 1] = 1 - u2[..., 1]; u2.astype("<f4").tofile(dst)
a = np.cross(u2[:, 1] - u2[:, 0], u2[:, 2] - u2[:, 0]); print("USED", abs(a).sum() / 2, "flipped", (a > 0).sum(), (a < 0).sum(), "tris", len(t), "labels", np.unique(lb))
