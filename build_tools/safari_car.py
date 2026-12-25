"""Builds the safari car (visitors/safari_car.scn comes from this, through visitors/build_car.gd).
Run: Blender -b -P build_tools/safari_car.py
Own frame: x right, y forward, z up, metres, the middle between the axles on the ground is 0. Every part is written to
build_tools/out/car_<part>.bin: positions, normals, colours (alpha = how open to the sky the point is), roughness + kind, indices."""
import bpy, bmesh, math, struct, os, sys
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
# what the shader does with a surface
PLAIN, PAINT, METAL, HEAD, TAIL, CLOTH, RUBBER, BLINK, LINER = range(9)
parts = {}
bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene

# ------------------------------------------------------------------ small tools
def emit(part, me, col, rough, kind, angle=38, weighted=True):
	"""Shades a mesh (smooth across small angles, flat faces stay flat) and adds its corners to a part."""
	bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
	bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
	if not me.polygons: return
	me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(angle))
	ob = bpy.data.objects.new("o", me); scn.collection.objects.link(ob)
	if weighted: m = ob.modifiers.new("w", "WEIGHTED_NORMAL"); m.keep_sharp = True; m.weight = 60
	ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); em = ev.to_mesh(); n = len(em.loops)
	li = np.empty(n, np.int32); em.loops.foreach_get("vertex_index", li)
	co = np.empty(len(em.vertices) * 3, np.float32); em.vertices.foreach_get("co", co); co = co.reshape(-1, 3)[li]
	no = np.empty(n * 3, np.float32); em.corner_normals.foreach_get("vector", no); no = no.reshape(-1, 3)
	if me.name in BENT: co, no = carry(co, no, BENT.pop(me.name))
	tris[sys._getframe(1).f_lineno] = tris.get(sys._getframe(1).f_lineno, 0) + n // 3
	c = np.tile(np.array([*col, 1.0], np.float32), (n, 1)); u = np.tile(np.array([rough, kind], np.float32), (n, 1))
	parts.setdefault(part, []).append((co, no, c, u)); ev.to_mesh_clear(); bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
BENT = {}; tris = {}
def carry(co, no, fn):
	"""Puts a flat panel in its place. Its normals are turned with it, so large bent panels shade without dents."""
	key = np.round(np.concatenate([co * 20000, no * 200], 1)).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
	P = np.empty((len(first), 3), np.float32); N = np.empty((len(first), 3), np.float32); e = 0.002; sign = 0
	for i, k in enumerate(first):
		u, v, w = map(float, co[k]); P[i] = fn(u, v, w); J = np.array([(fn(u + e, v, w) - fn(u - e, v, w)), (fn(u, v + e, w) - fn(u, v - e, w)), (fn(u, v, w + e) - fn(u, v, w - e))]).T / (2 * e)
		C = np.array([np.cross(J[:, 1], J[:, 2]), np.cross(J[:, 2], J[:, 0]), np.cross(J[:, 0], J[:, 1])]).T; det = np.dot(J[:, 0], C[:, 0]); sign += 1 if det > 0 else -1
		q = C @ no[k].astype(float) * (1 if det >= 0 else -1); l = np.linalg.norm(q); N[i] = q / l if l > 1e-9 else no[k]
	P = P[inv]; N = N[inv]
	if sign < 0: P = P.reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3); N = N.reshape(-1, 3, 3)[:, ::-1].reshape(-1, 3)
	return P, N
def mesh(v, f):
	me = bpy.data.meshes.new("m"); me.from_pydata([tuple(map(float, p)) for p in v], [], f); me.update(); return me
def fixed(me):
	bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); return me
def rounded(pts, r, n=4):
	"""A polygon with its corners rounded. r: one radius or one for each corner."""
	out = []; k = len(pts); rs = r if isinstance(r, (list, tuple)) else [r] * k
	for i in range(k):
		p = np.array(pts[i], float); a = np.array(pts[i - 1], float) - p; b = np.array(pts[(i + 1) % k], float) - p; la, lb = np.linalg.norm(a), np.linalg.norm(b)
		if rs[i] <= 0: out.append(tuple(p)); continue
		a /= la; b /= lb; half = math.acos(max(-1, min(1, a @ b))) / 2; t = min(rs[i] / math.tan(half), la * 0.49, lb * 0.49)
		p0 = p + a * t; p1 = p + b * t
		for j in range(n + 1): s = j / n; out.append(tuple((1 - s) ** 2 * p0 + 2 * s * (1 - s) * p + s * s * p1))
	return out
def flat(outline, holes=(), t=0.022, bev=0.005, gap=0.004, us=(), vs=(), res=1):
	"""A pressed panel: a flat shape with holes, thickness and rounded edges, cut along the given lines so that it can be bent."""
	cu = bpy.data.curves.new("c", "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"; cu.extrude = t / 2 - bev; cu.bevel_depth = bev; cu.bevel_resolution = res; cu.offset = -bev - gap / 2
	for ring in [outline, *holes]:
		s = cu.splines.new("POLY"); s.points.add(len(ring) - 1); s.use_cyclic_u = True
		for q, p in zip(s.points, ring): q.co = (p[0], p[1], 0, 1)
	ob = bpy.data.objects.new("c", cu); scn.collection.objects.link(ob); me = bpy.data.meshes.new_from_object(ob); bpy.data.objects.remove(ob)
	bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
	for u in us: bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(u, 0, 0), plane_no=(1, 0, 0), dist=1e-5)
	for v in vs: bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, v, 0), plane_no=(0, 1, 0), dist=1e-5)
	bm.to_mesh(me); bm.free(); return me
def bend(me, fn, flip=False):
	"""fn(u, v, w) puts every point of a flat panel in its place; w is 0 on the outside, negative inwards."""
	top = max(v.co.z for v in me.vertices)
	for v in me.vertices: v.co.z -= top
	me.name = "bent%d" % len(tris) + str(len(BENT)); BENT[me.name] = fn; me.update(); return me
def tube(path, r, seg=10, closed=False, cap=True):
	P = [Vector(p) for p in path]; n = len(P); rs = r if isinstance(r, (list, tuple)) else [r] * n; V = []; F = []; up = None
	for i in range(n):
		d = (P[(i + 1) % n] - P[i - 1]) if closed else (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]); d.normalize()
		if up is None: up = d.orthogonal().normalized()
		s = d.cross(up).normalized(); up = s.cross(d).normalized()
		for j in range(seg): a = math.tau * j / seg; V.append(P[i] + (up * math.cos(a) + s * math.sin(a)) * rs[i])
	for i in range(n if closed else n - 1):
		for j in range(seg): F.append((i * seg + j, i * seg + (j + 1) % seg, ((i + 1) % n) * seg + (j + 1) % seg, ((i + 1) % n) * seg + j))
	if cap and not closed: F += [tuple(range(seg)), tuple(reversed(range((n - 1) * seg, n * seg)))]
	return fixed(mesh(V, F))
def path(pts, r=0.05, n=4):
	"""A bent bar: straight pieces with rounded corners."""
	out = [Vector(pts[0])]
	for i in range(1, len(pts) - 1):
		p = Vector(pts[i]); a = Vector(pts[i - 1]) - p; b = Vector(pts[i + 1]) - p; t = min(r, a.length * 0.49, b.length * 0.49); p0 = p + a.normalized() * t; p1 = p + b.normalized() * t
		for j in range(n + 1): s = j / n; out.append((1 - s) ** 2 * p0 + 2 * s * (1 - s) * p + s * s * p1)
	return out + [Vector(pts[-1])]
def sweep(pts, prof, frame, closed=False):
	"""A profile (a closed ring of 2D points) carried along points; frame(i) gives its two axes there."""
	V = []; F = []; k = len(prof); n = len(pts)
	for i, p in enumerate(pts):
		a, b = frame(i)
		for q in prof: V.append(Vector(p) + Vector(a) * q[0] + Vector(b) * q[1])
	for i in range(n - 1):
		for j in range(k): F.append((i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j))
	F += [tuple(range(k)), tuple(reversed(range((n - 1) * k, n * k)))]
	return fixed(mesh(V, F))
def lathe(prof, seg=32, at=(0, 0, 0), axis="x", s=1, closed=False):
	"""Turned part: prof is a list of (along the axis, radius)."""
	V = []; F = []; k = len(prof)
	for i in range(seg):
		a = math.tau * i / seg; c, d = math.cos(a), math.sin(a)
		for x, r in prof: V.append((at[0] + s * x, at[1] + r * c, at[2] + r * d) if axis == "x" else (at[0] + r * c, at[1] + s * x, at[2] + r * d) if axis == "y" else (at[0] + r * c, at[1] + r * d, at[2] + s * x))
	for i in range(seg):
		for j in range(k if closed else k - 1): F.append((i * k + j, i * k + (j + 1) % k, ((i + 1) % seg) * k + (j + 1) % k, ((i + 1) % seg) * k + j))
	return fixed(mesh(V, F))
def box(c, size, bev=0.01, seg=2, rot=None, shape=None):
	bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
	if shape: 
		for v in bm.verts: v.co = Vector(shape(*v.co))
	if bev > 0: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bev, min(size) * 0.49), segments=seg, profile=0.5, affect="EDGES")
	if rot: bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(rot[1]), 3, rot[0]), verts=bm.verts)
	bmesh.ops.translate(bm, vec=c, verts=bm.verts); me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free(); return me
def arc(c, r, a0, a1, n): return [(c[0] + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), c[1] + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

# ------------------------------------------------------------------ sizes
R, W, TRACK, AX = 0.402, 0.25, 0.765, 1.55      # wheel radius, tyre width, half track, half wheelbase
SILL, BELT, ROOF = 0.52, 1.24, 1.98
FLOOR = 0.70
BLACK, DARK, GREY, STEEL = (0.018, 0.018, 0.018), (0.032, 0.032, 0.033), (0.10, 0.10, 0.10), (0.42, 0.42, 0.41)
BEIGE, KHAKI, CREAM = (0.36, 0.31, 0.23), (0.235, 0.185, 0.105), (0.55, 0.51, 0.42)
WHITE = (0.55, 0.55, 0.53)
def sx(z): return float(np.interp(z, [0.40, 0.52, 0.66, 0.90, 0.93, 0.97, 1.00, BELT, BELT + 0.02, 1.50, 1.75, ROOF], [0.795, 0.822, 0.846, 0.858, 0.866, 0.866, 0.858, 0.848, 0.841, 0.822, 0.797, 0.765]))
VS = [0.66, 0.90, 0.93, 0.97, 1.00, BELT, BELT + 0.02, 1.50, 1.75]
REAR, RR = -2.42, 0.075                          # the back wall, and how round its corners are
def side(s, inset=0.0):
	"""Side wall, going round the rear corner into the back."""
	y0 = REAR + RR
	def f(u, v, w):
		x = sx(v) - inset
		if u >= y0: return Vector((s * (x + w), u, v))
		a = min((y0 - u) / RR, math.pi / 2); return Vector((s * (x - RR + (RR + w) * math.cos(a)), y0 - (RR + w) * math.sin(a), v))
	return f
UREAR = REAR + RR - RR * math.pi / 2
CORNER = [REAR + RR - RR * math.radians(a) for a in (0.5, 15, 30, 45, 60, 75)]
RF, FY = 0.085, 2.08                              # roundness of the wings, where the front corner begins
def ztop(y): return 1.165 - 0.055 * max(0.0, (y - 0.98) / 1.15) ** 1.6
def wing(s):
	"""Front wing: up the side, round the shoulder and in to the bonnet; at the front it bends inwards."""
	def f(u, v, w):
		y = min(u, FY); zt = ztop(y) - RF; vv = v
		if v <= 1.08:
			z = v if v < 0.99 else 0.99 + (v - 0.99) * (zt - 0.99) / 0.09; x = sx(min(v, 1.0)); n = (1.0, 0.0)
		else:
			a = min((v - 1.08) / RF, math.pi / 2); x = 0.858 - RF + RF * math.cos(a); z = zt + RF * math.sin(a); n = (math.cos(a), math.sin(a)); over = max(0.0, v - 1.08 - RF * math.pi / 2); x -= over; z += over * 0.06
		b = min(max(0.0, u - FY) / RF, math.pi / 2); d = w * math.cos(b) - RF * (1 - math.cos(b))
		return Vector((s * (x + n[0] * d), y + (RF + w) * math.sin(b), z + n[1] * d))
	return f
VT = 1.08 + RF * math.pi / 2 + 0.105              # where the wing meets the bonnet
FU = FY + RF * math.pi / 2

# ------------------------------------------------------------------ outer body
paint = dict(col=(1, 1, 1), rough=0.34, kind=PAINT)
arch = 0.505; AZ = 0.43
def seal(ring, fn, r=0.0075, part="body", seg=6): emit(part, tube([fn(p[0], p[1], 0.0015) for p in ring], r, seg, closed=True), BLACK, 0.75, RUBBER)
def ws(y0, z): return y0 - (z - 1.20) * 0.53       # the windscreen leans back
for s in (-1, 1):
	S = side(s); fl = s < 0; G = wing(s)
	a = [p for p in arc((AX, AZ), arch, 169.5, 33, 22)]
	o = [(FU, 0.70), (FU, VT), (0.985, VT), (0.985, SILL)] + [(p[0], max(p[1], SILL)) for p in a] + [(a[-1][0] + 0.005, 0.70)]
	me = flat(o, us=[FY] + [FY + RF * math.radians(k) for k in (15, 30, 45, 60, 75)] + [1.3, 1.7], vs=[0.66, 0.90, 0.93, 0.97, 1.0, 1.08] + [1.08 + RF * math.radians(k) for k in (15, 30, 45, 60, 75, 90)])
	emit("body", bend(me, G, fl), **paint)
	# front door, its window frame leaning with the windscreen
	door = rounded([(0.98, 0.545), (0.98, 1.16), (ws(0.90, 1.24), 1.24), (ws(0.90, 1.90), 1.90), (-0.12, 1.90), (-0.12, 0.545)], [0.03, 0.01, 0.02, 0.05, 0.04, 0.05])
	win = rounded([(ws(0.80, 1.285), 1.285), (ws(0.80, 1.835), 1.835), (-0.055, 1.835), (-0.055, 1.285)], [0.03, 0.05, 0.05, 0.05])
	emit("body", bend(flat(door, [win], us=[0.4], vs=VS), S, fl), **paint); seal(win, S)
	back = rounded([(-0.12, 0.545), (-0.12, 1.90), (-1.04, 1.90), (-1.04, 0.86), (-0.99, 0.545)], [0.05, 0.04, 0.04, 0.10, 0.03])
	win2 = rounded([(-0.185, 1.285), (-0.185, 1.835), (-0.985, 1.835), (-0.985, 1.285)], 0.05)
	emit("body", bend(flat(back, [win2], us=[-0.55], vs=VS), S, fl), **paint); seal(win2, S)
	# rear wing with the long sliding window
	a = arc((-AX, AZ), arch, 10.5, 169.5, 26)
	o = [(UREAR, SILL + 0.06), (-AX - arch - 0.01, SILL + 0.06)] + [(p[0], max(p[1], SILL)) for p in reversed(a)] + [(-1.045, SILL + 0.01), (-1.045, 1.90), (UREAR, 1.90)]
	o = [q for q in o if not (q[0] > -1.045 - 1e-6 and q[1] < 0.53 and q[0] > -1.04)]
	win3 = rounded([(-1.11, 1.285), (-1.11, 1.835), (-2.285, 1.835), (-2.285, 1.285)], 0.05)
	emit("body", bend(flat(o, [win3], us=CORNER + [-1.5, -2.0], vs=VS), S, fl), **paint); seal(win3, S)
	for y in (-0.585, -1.70): emit("body", box((s * (sx(1.56) - 0.012), y, 1.56), (0.016, 0.026, 0.56), 0.004, 1, ("Y", -s * 6.0)), DARK, 0.5, PLAIN)
	# the post beside the windscreen
	post = [(0.985, 1.165), (ws(0.965, 1.20), 1.215), (ws(0.965, 1.90), 1.90), (ws(0.90, 1.90), 1.90), (ws(0.90, 1.24), 1.24), (0.98, 1.165)]
	emit("body", bend(flat(post, gap=0.002, vs=VS), S, fl), **paint)
	# what fills the gaps and closes the doors inside
	emit("body", bend(flat([(1.0, 1.10), (ws(0.955, 1.24), 1.24), (ws(0.955, 1.92), 1.92), (ws(0.83, 1.92), 1.92), (ws(0.83, 1.30), 1.30), (0.90, 1.10)], t=0.008, bev=0.002, vs=[BELT, 1.5, 1.75]), side(s, 0.027), fl), BLACK, 0.9, PLAIN)
	emit("body", bend(flat([(1.0, SILL + 0.02), (1.0, 1.20), (-1.02, 1.20), (-1.02, SILL + 0.02)], t=0.008, bev=0.002, vs=VS), side(s, 0.026), fl), BLACK, 0.9, PLAIN)
	emit("body", bend(flat([(ws(0.95, 1.9), 1.89), (ws(0.95, 1.9), 1.93), (-2.36, 1.93), (-2.36, 1.89)], t=0.008, bev=0.002), side(s, 0.02), fl), BLACK, 0.9, PLAIN)
	for y in (-0.12, -1.04): emit("body", box((s * (sx(1.57) - 0.035), y, 1.57), (0.02, 0.06, 0.68), 0.004, 1, ("Y", -s * 6.0)), BLACK, 0.8, PLAIN)
	for (y0, y1) in ((0.93, -0.09), (-0.16, -0.98)):
		card = rounded([(y0, 0.72), (y0, 1.24), (y1, 1.24), (y1, 0.72)], 0.04); m = side(s, 0.045); emit("inside", bend(flat(card, t=0.02, bev=0.006), m, fl), BEIGE, 0.8, PLAIN)
		mid = (y0 + y1) / 2; emit("inside", box((s * (sx(1.0) - 0.095), mid - 0.05, 1.03), (0.055, 0.34, 0.05), 0.018, 2), DARK, 0.7, PLAIN)
		emit("inside", box((s * (sx(1.0) - 0.080), mid + 0.24, 1.10), (0.012, 0.11, 0.025), 0.005, 1), STEEL, 0.35, METAL)
	emit("inside", bend(flat([(-1.0, 0.72), (-1.0, 1.24), (-2.36, 1.24), (-2.36, 0.72)], t=0.02, bev=0.006), side(s, 0.045), fl), BEIGE, 0.8, PLAIN)
	# door handles, hinges, fuel cap
	for y in (0.03, -0.92):
		emit("body", box((s * (sx(1.12) + 0.001), y, 1.13), (0.006, 0.17, 0.055), 0.003, 1), DARK, 0.5, PLAIN); emit("body", tube(path([(s * (sx(1.12)), y + 0.065, 1.135), (s * (sx(1.12) + 0.038), y + 0.055, 1.135), (s * (sx(1.12) + 0.038), y - 0.055, 1.135), (s * (sx(1.12)), y - 0.065, 1.135)], 0.02, 3), 0.0095, 8), DARK, 0.42, PLAIN)
	for y in (0.985, -0.115):
		for z in (0.70, 1.13): emit("body", tube([(s * (sx(z) + 0.004), y, z - 0.035), (s * (sx(z) + 0.004), y, z + 0.035)], 0.011, 8), (1, 1, 1), 0.4, PAINT)
	# wheel arch edges in black rubber
	for y in (AX, -AX):
		lo, hi = (12, 146) if y > 0 else (17, 169); q = arc((y, AZ), arch - 0.012, 180 - 169 if y < 0 else 34, 169, 26)
		prof = [(-0.012, -0.050), (0.012, -0.012), (0.034, 0.000), (0.040, 0.012), (0.036, 0.034), (0.022, 0.045), (0.008, 0.046), (0.0, 0.030)]
		pts = [Vector((s * sx(max(p[1], 0.5)), p[0], p[1])) for p in q]
		emit("body", sweep(pts, prof, lambda i: (Vector((0, q[i][0] - y, q[i][1] - AZ)).normalized(), Vector((s, 0, 0)))), DARK, 0.62, RUBBER)
		ln = arc((y, AZ), arch - 0.006, 0, 180, 16); V = [(s * x, p[0], p[1]) for p in ln for x in (0.52, 0.845)]
		F = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(16)] + [tuple(range(0, 34, 2))]
		me = fixed(mesh(V, F)); emit("body", me, BLACK, 0.95, RUBBER)
		me = mesh(V, F); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); emit("body", me, BLACK, 0.95, RUBBER)
	# mud flaps
	emit("body", box((s * 0.765, -AX - 0.55, 0.42), (0.27, 0.012, 0.30), 0.004, 1), BLACK, 0.8, RUBBER)
	emit("body", box((s * 0.765, AX - 0.55, 0.43), (0.22, 0.012, 0.24), 0.004, 1), BLACK, 0.8, RUBBER)
	# step: a plate on brackets, with ribs
	emit("body", box((s * 0.885, 0.0, 0.445), (0.16, 1.80, 0.035), 0.012, 2), DARK, 0.55, METAL)
	for i in range(18): emit("body", box((s * 0.885, 0.83 - i * 0.0976, 0.465), (0.115, 0.022, 0.012), 0.0, 1), GREY, 0.6, PLAIN)
	for y in (0.7, 0.0, -0.7): emit("body", tube([(s * 0.55, y, 0.52), (s * 0.84, y, 0.44)], 0.017, 6), BLACK, 0.8, PLAIN)
	# rear lamps: indicator over tail light over reversing light
	for z, col, k, h in ((1.055, (0.62, 0.17, 0.02), BLINK, 0.075), (0.955, (0.42, 0.012, 0.010), TAIL, 0.105), (0.865, (0.58, 0.58, 0.56), PLAIN, 0.06)):
		emit("body", box((s * 0.728, REAR - 0.016, z), (0.095, 0.030, h), 0.012, 2), col, 0.12, k)
	emit("body", box((s * 0.728, REAR - 0.004, 0.965), (0.118, 0.022, 0.290), 0.012, 2), DARK, 0.5, PLAIN)
	# gutter over the doors
	emit("body", tube(path([(s * (sx(1.90) - 0.02), ws(0.98, 1.925), 1.925), (s * (sx(1.925) + 0.008), ws(0.98, 1.925) - 0.05, 1.925), (s * (sx(1.925) + 0.008), REAR + 0.06, 1.925), (s * (sx(1.90) - 0.04), REAR - 0.004, 1.925)], 0.03, 3), 0.0095, 6), (1, 1, 1), 0.4, PAINT)
	# mirror
	ms = 0.858; emit("body", tube(path([(s * (ms - 0.02), 0.80, 1.20), (s * (ms + 0.13), 0.84, 1.22), (s * (ms + 0.13), 0.84, 1.34)], 0.04), 0.010, 8), BLACK, 0.5, PLAIN)
	emit("body", box((s * (ms + 0.135), 0.845, 1.40), (0.165, 0.055, 0.235), 0.024, 3, ("Z", -s * 6)), DARK, 0.5, PLAIN)
	emit("body", box((s * (ms + 0.133), 0.8155, 1.40), (0.140, 0.004, 0.205), 0.002, 1, ("Z", -s * 6)), (0.62, 0.66, 0.68), 0.04, METAL)
	emit("body", box((s * (0.858 + 0.008), 1.30 if s > 0 else 1.22, 1.02), (0.018, 0.075, 0.035), 0.008, 2), (0.62, 0.17, 0.02), 0.15, BLINK)      # side repeater
emit("body", lathe([(0, 0), (0.006, 0.072), (0.0, 0.078), (-0.02, 0.078)], 20, (-0.853, -2.13, 1.08), "x", -1), (1, 1, 1), 0.36, PAINT)      # fuel flap

def hood(u, v, w):
	y = min(v, FY); b = min(max(0.0, v - FY) / RF, math.pi / 2); q = abs(u) / 0.665; f = max(0.0, (y - 0.98) / 1.15)
	z = ztop(y) + (1 - 0.92 * math.sin(b)) * (0.012 + 0.030 * (1 - q * q) + 0.020 * (1 - max(0, min(1, (abs(u) - 0.34 + 0.06 * f) / 0.07)) ** 2 * (3 - 2 * max(0, min(1, (abs(u) - 0.34 + 0.06 * f) / 0.07)))))
	d = w * math.cos(b) - RF * (1 - math.cos(b)); return Vector((u, y + (RF + w) * math.sin(b), z + d))
emit("body", bend(flat(rounded([(-0.665, 0.995), (0.665, 0.995), (0.665, FU), (-0.665, FU)], 0.012), us=[-0.5, -0.41, -0.375, -0.34, -0.305, -0.27, 0, 0.27, 0.305, 0.34, 0.375, 0.41, 0.5], vs=[1.3, 1.6, 1.85, FY] + [FY + RF * math.radians(k) for k in (15, 30, 45, 60, 75)]), hood), **paint)
emit("body", box((0, 1.52, 0.86), (1.24, 1.02, 0.36), 0.03, 1), BLACK, 0.95, PLAIN); emit("body", box((0, FY + 0.045, 1.0), (1.50, 0.03, 0.09), 0.004, 1), BLACK, 0.95, PLAIN)
for x in (-0.50, 0.50): emit("body", box((x, 1.80, ztop(1.8) + 0.024), (0.034, 0.075, 0.018), 0.006, 1), BLACK, 0.6, RUBBER)      # bonnet catches

# front: a pressed frame round the grille, round lamps
FYF = FY + RF - 0.004
lamps = [arc((x, 0.865), 0.107, 0, 360, 28)[:-1] for x in (-0.60, 0.60)]
grille = rounded([(-0.455, 0.755), (0.455, 0.755), (0.455, 0.985), (-0.455, 0.985)], 0.03)
emit("body", bend(flat(rounded([(-0.772, 0.70), (0.772, 0.70), (0.772, 1.024), (-0.772, 1.024)], 0.02), [grille] + lamps, t=0.03, bev=0.007, res=2), lambda u, v, w: Vector((u, FYF + w, v)), True), **paint)
emit("body", box((0, FYF - 0.075, 0.87), (1.5, 0.02, 0.34), 0.002, 1), BLACK, 0.95, PLAIN)
for i in range(5): emit("body", box((0, FYF - 0.014, 0.785 + i * 0.0425), (0.905, 0.026, 0.017), 0.005, 1, ("X", -18)), DARK, 0.45, PLAIN)
for x in (-0.30, -0.15, 0, 0.15, 0.30): emit("body", box((x, FYF - 0.026, 0.87), (0.012, 0.02, 0.22), 0.003, 1), DARK, 0.5, PLAIN)
for s in (-1, 1):
	c = (s * 0.60, FYF, 0.865)
	emit("body", lathe([(-0.012, 0.113), (0.006, 0.112), (0.010, 0.104), (0.004, 0.096), (-0.02, 0.095)], 28, c, "y"), STEEL, 0.22, METAL)
	emit("body", lathe([(-0.075, 0.0), (-0.072, 0.03), (-0.055, 0.06), (-0.02, 0.095)], 28, c, "y"), (0.80, 0.80, 0.80), 0.10, METAL)
	emit("body", lathe([(-0.070, 0.0), (-0.045, 0.020), (-0.035, 0.0)], 12, c, "y"), (0.9, 0.88, 0.80), 0.2, HEAD)
	emit("lens", lathe([(0.012, 0.0), (0.010, 0.04), (0.004, 0.075), (-0.008, 0.096)], 28, c, "y"), (0.9, 0.9, 0.9), 0.05, HEAD)
	emit("body", box((s * 0.735, FYF + 0.004, 0.865), (0.052, 0.03, 0.13), 0.012, 2), (0.62, 0.17, 0.02), 0.13, BLINK)
# cowl, windscreen frame, wipers
emit("body", box((0, 0.985, 1.175), (1.46, 0.10, 0.03), 0.008, 1, ("X", 8)), BLACK, 0.6, PLAIN)
for i in range(14): emit("body", box((-0.52 + i * 0.08, 0.99, 1.192), (0.05, 0.045, 0.006), 0.002, 1, ("X", 8)), DARK, 0.6, PLAIN)
LEAN = math.atan(0.53); SL = 0.72 / math.cos(LEAN)
def screen(u, v, w):
	y = 0.968 - v * math.sin(LEAN); z = 1.195 + v * math.cos(LEAN); y -= 0.035 * (u / 0.75) ** 2 * 0.6; return Vector((u, y + w * math.cos(LEAN), z + w * math.sin(LEAN)))
wide = lambda v: sx(1.195 + v * math.cos(LEAN)) - 0.004
UX = [-0.6, -0.45, -0.3, -0.15, 0, 0.15, 0.3, 0.45, 0.6]
glassw = rounded([(-wide(0.07) + 0.062, 0.07), (wide(0.07) - 0.062, 0.07), (wide(0.74) - 0.062, 0.74), (-wide(0.74) + 0.062, 0.74)], 0.07)
emit("body", bend(flat([(-wide(0.0), 0.0), (wide(0.0), 0.0), (wide(0.4), 0.4), (wide(SL), SL), (-wide(SL), SL), (-wide(0.4), 0.4)], [glassw], t=0.03, us=UX), screen, True), **paint)
seal(glassw, screen, 0.011)
big = [(p[0] * 1.012, 0.405 + (p[1] - 0.405) * 1.02) for p in glassw]
emit("glass", bend(flat(big, t=0.006, bev=0.001, gap=0, us=UX), lambda u, v, w: screen(u, v, w - 0.010), True), (0.05, 0.065, 0.06), 0.03, PLAIN)
for x0 in (-0.42, 0.22):
	a = screen(x0, 0.0, 0.03); b = screen(x0 + 0.12, 0.23, 0.028); emit("body", tube([a, a.lerp(b, 0.5) + Vector((0, 0.012, 0.008)), b], [0.009, 0.007, 0.005], 6), BLACK, 0.5, PLAIN)
	emit("body", tube([screen(x0 - 0.12, 0.215, 0.014), screen(x0 + 0.36, 0.245, 0.014)], 0.006, 5), BLACK, 0.6, RUBBER)
# side and rear glass. The driver keeps his window down.
def pane(ring, fn, flip=False, us=(), vs=()):
	c = np.mean(np.array(ring), axis=0); emit("glass", bend(flat([(c[0] + (p[0] - c[0]) * 1.02, c[1] + (p[1] - c[1]) * 1.02) for p in ring], t=0.005, bev=0.001, gap=0, us=us, vs=vs), lambda u, v, w: fn(u, v, w - 0.010), flip), (0.045, 0.06, 0.055), 0.03, PLAIN)
for s in (-1, 1):
	S = side(s); f = s < 0
	if s < 0: pane(rounded([(ws(0.80, 1.285), 1.285), (ws(0.80, 1.62), 1.62), (-0.055, 1.62), (-0.055, 1.285)], [0.03, 0.005, 0.005, 0.05]), S, f, vs=[1.40, 1.50])      # half open
	pane(rounded([(-0.185, 1.285), (-0.185, 1.835), (-0.985, 1.835), (-0.985, 1.285)], 0.05), S, f, vs=[1.40, 1.50, 1.62, 1.75])
	pane(rounded([(-1.11, 1.285), (-1.11, 1.835), (-2.285, 1.835), (-2.285, 1.285)], 0.05), S, f, vs=[1.40, 1.50, 1.62, 1.75])
# back: two doors, each with a window; the spare hangs on the right one
Bk = lambda u, v, w: Vector((u, REAR - w, v)); inn = RR + 0.002
for s in (-1, 1):
	o = [(s * 0.002, 0.60), (s * (sx(0.60) - inn), 0.60), (s * (sx(0.95) - inn), 0.95), (s * (sx(BELT) - inn), BELT), (s * (sx(1.60) - inn), 1.60), (s * (sx(1.90) - inn), 1.90), (s * 0.002, 1.90)]
	h = rounded([(s * 0.055, 1.30), (s * (sx(1.30) - inn - 0.055), 1.30), (s * (sx(1.835) - inn - 0.055), 1.835), (s * 0.055, 1.835)], 0.05)
	emit("body", bend(flat(o, [h], vs=[0.95, 1.12]), Bk), **paint); seal(h, Bk); pane(h, Bk)
	emit("body", bend(flat(rounded([(s * 0.08, 0.70), (s * 0.60, 0.70), (s * 0.60, 1.18), (s * 0.08, 1.18)], 0.05), t=0.012, bev=0.005), lambda u, v, w: Vector((u, REAR - 0.004 - w, v))), **paint)
	for z in (0.74, 1.14, 1.80): emit("body", box((s * (sx(z) - inn - 0.006), REAR - 0.006, z), (0.075, 0.018, 0.032), 0.006, 1), (1, 1, 1), 0.4, PAINT)
emit("body", box((0, REAR + 0.03, 1.25), (1.50, 0.012, 1.28), 0.002, 1, shape=lambda x, y, z: (x * (1.0 if z < 0 else 0.90), y, z)) if False else box((0, REAR + 0.024, 0.92), (1.50, 0.010, 0.62), 0.002, 1), BEIGE, 0.8, PLAIN)
emit("body", box((-0.05, REAR - 0.028, 1.215), (0.10, 0.035, 0.030), 0.010, 2), DARK, 0.45, PLAIN)
# roof with a long opening
hole = rounded([(-0.60, 0.10), (0.60, 0.10), (0.60, -2.16), (-0.60, -2.16)], 0.10)
RX, RY0, RY1 = 0.772, 0.590, REAR + 0.004
def roof(u, v, w):
	d = min(RX - abs(u), RY0 - v, v - RY1); r = 0.055; e = max(0.0, min(d, r)); z = ROOF - 0.050 + math.sqrt(max(0.0, r * r - (r - e) ** 2)) + 0.045 * (1 - (u / RX) ** 2); return Vector((u, v, z + w))
E = [0.004, 0.012, 0.025, 0.055]
emit("body", bend(flat(rounded([(-RX, RY0), (RX, RY0), (RX, RY1), (-RX, RY1)], 0.06), [hole], t=0.02, gap=0, us=[-RX + e for e in E] + [RX - e for e in E] + [-0.4, -0.2, 0, 0.2, 0.4], vs=[RY0 - e for e in E] + [RY1 + e for e in E]), roof), **paint)
emit("inside", bend(flat(rounded([(-0.74, 0.54), (0.74, 0.54), (0.74, -2.38), (-0.74, -2.38)], 0.05), [rounded([(-0.605, 0.105), (0.605, 0.105), (0.605, -2.165), (-0.605, -2.165)], 0.10)], t=0.012, us=[-0.4, 0, 0.4]), lambda u, v, w: roof(u * 0.98, v, w) - Vector((0, 0, 0.024))), CREAM, 0.85, LINER)
emit("body", tube([roof(p[0], p[1], 0.004) for p in rounded([(-0.60, 0.10), (0.60, 0.10), (0.60, -2.16), (-0.60, -2.16)], 0.10, 6)], 0.024, 8, closed=True), BLACK, 0.7, RUBBER)
# the lid, up on its struts
LID = 2.66; LX, LY0, LY1 = 0.70, 0.20, -2.27
def lid(u, v, w):
	d = min(LX - abs(u), LY0 - v, v - LY1); r = 0.05; e = max(0.0, min(d, r)); return Vector((u * 1.0, v, LID - 0.045 + math.sqrt(max(0.0, r * r - (r - e) ** 2)) + 0.05 * (1 - (u / LX) ** 2) + w))
lo = rounded([(-LX, LY0), (LX, LY0), (LX, LY1), (-LX, LY1)], 0.12, 7)
emit("body", bend(flat(lo, t=0.018, gap=0, us=[-LX + e for e in E] + [LX - e for e in E] + [-0.4, -0.2, 0, 0.2, 0.4], vs=[LY0 - e for e in E] + [LY1 + e for e in E]), lid), **paint)
emit("body", bend(flat(rounded([(-LX + 0.04, LY0 - 0.04), (LX - 0.04, LY0 - 0.04), (LX - 0.04, LY1 + 0.04), (-LX + 0.04, LY1 + 0.04)], 0.10), t=0.006, bev=0.002, us=[-0.4, 0, 0.4]), lambda u, v, w: lid(u, v, w) - Vector((0, 0, 0.026))), CREAM, 0.8, LINER)
emit("body", tube([Vector((p[0] * 0.988, p[1], LID - 0.052)) for p in lo], 0.013, 8, closed=True), BLACK, 0.7, RUBBER)
for y in (-0.35, -1.05, -1.75): emit("body", tube([(-0.64, y, LID - 0.034), (0, y, LID + 0.012), (0.64, y, LID - 0.034)], 0.010, 6), STEEL, 0.4, METAL)
for s in (-1, 1):
	for y in (0.02, -1.04, -2.08):
		emit("body", tube([(s * 0.635, y, 1.985), (s * 0.635, y, LID - 0.045)], 0.013, 8), STEEL, 0.3, METAL); emit("body", box((s * 0.635, y, 1.995), (0.05, 0.075, 0.022), 0.005, 1), DARK, 0.5, PLAIN)
	for y0, y1 in ((0.0, -0.62), (-2.06, -1.44)): emit("body", tube([(s * 0.635, y0, 2.02), (s * 0.635, (y0 + y1) / 2, 2.31)], 0.014, 8), BLACK, 0.4, PLAIN); emit("body", tube([(s * 0.635, (y0 + y1) / 2, 2.31), (s * 0.635, y1, LID - 0.05)], 0.007, 6), STEEL, 0.15, METAL)

# ------------------------------------------------------------------ steelwork outside
emit("body", box((0, 2.29, 0.60), (1.74, 0.12, 0.17), 0.018, 2), DARK, 0.5, METAL)
for s in (-1, 1):
	emit("body", box((s * 0.42, 2.20, 0.60), (0.08, 0.14, 0.12), 0.008, 1), BLACK, 0.7, PLAIN)
	emit("body", tube(path([(s * 0.60, 2.345, 0.545), (s * 0.60, 2.40, 0.545), (s * 0.60, 2.40, 0.60), (s * 0.60, 2.345, 0.60)], 0.02), 0.011, 6), (0.30, 0.03, 0.02), 0.5, PLAIN)
	emit("body", lathe([(-0.05, 0.0), (-0.05, 0.05), (0.0, 0.082), (0.02, 0.085), (0.02, 0.075)], 24, (s * 0.27, 2.385, 0.785), "y"), BLACK, 0.4, PLAIN); emit("body", lathe([(-0.045, 0.0), (-0.042, 0.02), (-0.025, 0.05), (0.012, 0.076)], 24, (s * 0.27, 2.385, 0.785), "y"), (0.62, 0.62, 0.62), 0.10, METAL); emit("body", lathe([(-0.04, 0.0), (-0.035, 0.016), (-0.012, 0.018), (-0.008, 0.0)], 12, (s * 0.27, 2.385, 0.785), "y"), DARK, 0.3, METAL)
	emit("lens", lathe([(0.026, 0.0), (0.022, 0.05), (0.013, 0.078)], 24, (s * 0.27, 2.385, 0.785), "y"), (0.9, 0.9, 0.9), 0.05, PLAIN); emit("body", tube([(s * 0.27, 2.34, 0.68), (s * 0.27, 2.36, 0.72)], 0.014, 6), BLACK, 0.5, PLAIN)
	emit("body", tube(path([(s * 0.46, 2.315, 0.66), (s * 0.46, 2.335, 1.09), (0, 2.335, 1.09)], 0.10, 6), 0.027, 10, cap=False), BLACK, 0.38, METAL)
	emit("body", tube(path([(s * 0.46, 2.325, 1.00), (s * 0.78, 2.315, 1.00), (s * 0.84, 2.25, 0.88), (s * 0.84, 2.27, 0.66)], 0.10, 6), 0.022, 10), BLACK, 0.38, METAL)
	emit("body", tube([(s * 0.46, 2.325, 0.84), (s * 0.84, 2.262, 0.80)], 0.016, 8), BLACK, 0.38, METAL)
emit("body", tube([(-0.46, 2.328, 0.90), (0.46, 2.328, 0.90)], 0.020, 10), BLACK, 0.38, METAL)
emit("body", box((0, 2.353, 0.605), (0.46, 0.006, 0.105), 0.003, 1), WHITE, 0.45, PLAIN)      # blank plate
emit("body", box((0, 2.05, 0.545), (1.0, 0.36, 0.012), 0.004, 1, ("X", -20)), BLACK, 0.8, PLAIN)
# rear bumper with a tread, tow hitch, blank plate, ladder
emit("body", box((0, -2.52, 0.555), (1.66, 0.17, 0.12), 0.018, 2), DARK, 0.5, METAL); emit("body", box((0, -2.52, 0.618), (0.9, 0.13, 0.012), 0.003, 1), GREY, 0.65, PLAIN)
for i in range(9): emit("body", box((-0.36 + i * 0.09, -2.52, 0.627), (0.05, 0.10, 0.008), 0.002, 1), DARK, 0.6, PLAIN)
emit("body", box((0, -2.64, 0.50), (0.06, 0.12, 0.05), 0.01, 1), BLACK, 0.6, METAL); emit("body", lathe([(0, 0.0), (0.0, 0.018), (0.035, 0.014), (0.05, 0.026), (0.075, 0.018), (0.082, 0.0)], 12, (0, -2.68, 0.52), "z"), STEEL, 0.3, METAL)
emit("body", box((-0.50, REAR - 0.022, 0.755), (0.40, 0.006, 0.125), 0.003, 1), WHITE, 0.45, PLAIN)
for s in (-1, 1): emit("body", box((s * 0.60, -2.607, 0.555), (0.12, 0.008, 0.05), 0.003, 1), (0.42, 0.012, 0.010), 0.15, PLAIN)
for x in (-0.66, -0.36): emit("body", tube(path([(x, REAR - 0.05, 0.86), (x, REAR - 0.075, 0.92), (x, REAR - 0.075, 1.93), (x, REAR + 0.0, 2.03), (x, REAR + 0.14, 2.035)], 0.06), 0.012, 8), DARK, 0.4, METAL)
for z in (0.95, 1.19, 1.43, 1.67, 1.88): emit("body", tube([(-0.66, REAR - 0.075, z), (-0.36, REAR - 0.075, z)], 0.010, 7), DARK, 0.4, METAL)
# snorkel up the right hand post
sn = [Vector((0.862, 1.26, 1.03)), Vector((0.905, 1.20, 1.04)), Vector((0.912, 1.10, 1.09)), Vector((0.905, 1.01, 1.19)), Vector((0.890, 0.93, 1.32)), Vector((0.845, 0.71, 1.72)), Vector((0.825, 0.63, 1.90)), Vector((0.822, 0.605, 2.00)), Vector((0.822, 0.60, 2.08))]
def snf(i): d = (sn[min(i + 1, len(sn) - 1)] - sn[max(i - 1, 0)]).normalized(); a = Vector((1, 0, 0)); a = (a - d * a.dot(d)).normalized(); return a, d.cross(a)
emit("body", sweep(sn, [(math.copysign(abs(math.cos(t)) ** 0.6, math.cos(t)) * 0.030, math.copysign(abs(math.sin(t)) ** 0.6, math.sin(t)) * 0.040) for t in np.linspace(0, math.tau, 13)[:-1]], snf), DARK, 0.5, PLAIN)
emit("body", box((0.822, 0.625, 2.135), (0.095, 0.15, 0.125), 0.028, 3), DARK, 0.5, PLAIN); emit("body", box((0.822, 0.702, 2.135), (0.068, 0.012, 0.095), 0.004, 1), BLACK, 0.9, PLAIN)
for i in range(4): emit("body", box((0.822, 0.709, 2.105 + i * 0.02), (0.07, 0.006, 0.006), 0.001, 1), DARK, 0.5, PLAIN)
emit("body", tube([(0.835, 0.66, 1.86), (0.80, 0.645, 1.86)], 0.012, 6), BLACK, 0.6, PLAIN)
emit("body", tube([(-0.70, 1.02, 1.19), (-0.74, 0.86, 1.55), (-0.76, 0.66, 2.20)], [0.006, 0.004, 0.002], 5), BLACK, 0.4, PLAIN)      # aerial

# ------------------------------------------------------------------ underneath
for s in (-1, 1):
	emit("body", box((s * 0.42, -0.08, 0.535), (0.07, 4.5, 0.12), 0.006, 1), BLACK, 0.85, PLAIN)
	for y in (AX, -AX): emit("body", tube([(s * 0.50, y + 0.55, 0.52), (s * 0.50, y + 0.25, 0.40), (s * 0.50, y, 0.37), (s * 0.50, y - 0.25, 0.40), (s * 0.50, y - 0.55, 0.52)], 0.026, 6), BLACK, 0.8, METAL); emit("body", tube([(s * 0.52, y - 0.06, 0.40), (s * 0.47, y + 0.03, 0.75)], 0.028, 8), (0.05, 0.05, 0.05), 0.5, PLAIN)
for y in (AX, -AX): emit("body", tube([(-0.64, y, R), (0.64, y, R)], 0.042, 10), BLACK, 0.7, METAL); emit("body", lathe([(-0.12, 0.05), (-0.08, 0.12), (0, 0.145), (0.08, 0.12), (0.12, 0.05)], 14, (0.12, y, R), "x"), BLACK, 0.7, METAL)
emit("body", tube([(0.12, AX, 0.42), (0.10, 0.5, 0.55), (0.12, -AX, 0.42)], 0.034, 8), BLACK, 0.6, METAL); emit("body", box((0.0, 0.75, 0.56), (0.34, 0.9, 0.24), 0.05, 1), BLACK, 0.7, METAL)
emit("body", box((-0.12, -2.05, 0.53), (0.70, 0.55, 0.20), 0.04, 1), BLACK, 0.6, PLAIN); emit("body", tube(path([(-0.28, 1.0, 0.50), (-0.30, -0.9, 0.50), (-0.62, -1.15, 0.62), (-0.62, -2.0, 0.60), (-0.70, -2.5, 0.46)], 0.12), 0.028, 8), (0.10, 0.085, 0.07), 0.7, METAL)
emit("body", box((0, -0.70, 0.655), (1.60, 3.36, 0.03), 0.004, 1), BLACK, 0.9, PLAIN)

# ------------------------------------------------------------------ wheels
def wheel(part, at=(0, 0, 0), s=1, axis="x", tread=True):
	"""Outside of the wheel looks along +axis * s. Steel wheel with round holes, all-terrain tyre."""
	h = W / 2; seg = 48; k = 1.0
	prof = [(-h * 0.72, 0.205), (-h * 0.90, 0.222), (-h * 1.0, 0.262), (-h * 1.03, 0.305), (-h * 0.97, 0.345), (-h * 0.86, 0.376), (-h * 0.70, R - 0.0115), (0, R - 0.0085), (h * 0.70, R - 0.0115), (h * 0.86, 0.376), (h * 0.97, 0.345), (h * 1.03, 0.305), (h * 1.0, 0.262), (h * 0.90, 0.222), (h * 0.72, 0.205)]
	def turn(me): 
		if axis == "y":
			for v in me.vertices: v.co = Vector((v.co.y, v.co.x, v.co.z)) if False else Vector((-v.co.y * s, v.co.x * s, v.co.z)); 
			for v in me.vertices: v.co += Vector(at)
		else:
			for v in me.vertices: v.co = Vector((v.co.x * s, v.co.y * s, v.co.z)) + Vector(at)
		me.update(); return me
	emit(part, turn(lathe(prof, seg)), (0.020, 0.0195, 0.019), 0.86, RUBBER, 50, False)
	if tread:
		V = []; F = []
		def block(x0, x1, a0, a1, lean, r0, r1, wrap=0.0):
			b = len(V)
			for r, q in ((r0, 0.0), (r1, 0.10)):
				for x, a in ((x0, a0), (x1, a0 + lean), (x1, a1 + lean), (x0, a1)):
					cx = (x0 + x1) / 2; ca = (a0 + a1 + lean) / 2; X = x + (cx - x) * q; A = a + (ca - a) * q; rr = r - wrap * max(0.0, (abs(X) - h * 0.70) / (h * 0.30)); V.append((X, rr * math.cos(A), rr * math.sin(A)))
			F.extend([(b + 4, b + 5, b + 6, b + 7)] + [(b + i, b + (i + 1) % 4, b + 4 + (i + 1) % 4, b + 4 + i) for i in range(4)])
		n = 26; st = math.tau / n
		for i in range(n):
			a = i * st
			for x0, x1, off, le in ((-0.040, -0.004, 0.0, 0.05), (0.004, 0.040, 0.5, 0.05), (-0.083, -0.047, 0.45, -0.04), (0.047, 0.083, 0.95, -0.04)): block(x0, x1, a + off * st, a + (off + 0.72) * st, le, R - 0.016, R)
			for sg in (-1, 1): block(sg * 0.089, sg * 0.127, a + (0.1 if sg < 0 else 0.6) * st, a + (0.70 if sg < 0 else 1.2) * st, 0.0, R - 0.020, R - 0.001, 0.045)
		me = mesh(V, F); bm = bmesh.new(); bm.from_mesh(me)
		for f in bm.faces:
			c = f.calc_center_median(); f.normal_update()
		bm.to_mesh(me); bm.free(); me = fixed(me); emit(part, turn(me), (0.024, 0.0235, 0.023), 0.88, RUBBER, 25, False)
	col = (0.36, 0.355, 0.33)
	emit(part, turn(lathe([(h * 0.60, 0.150), (h * 0.62, 0.168), (h * 0.40, 0.180), (h * 0.55, 0.188), (h * 0.78, 0.198), (h * 0.88, 0.215), (h * 0.94, 0.212), (h * 0.84, 0.192), (h * 0.60, 0.182), (-h * 0.8, 0.180), (-h * 0.9, 0.21)], 32)), col, 0.42, PLAIN, 30)
	holes = [arc((0.118 * math.cos(q), 0.118 * math.sin(q)), 0.021, 0, 360, 9)[:-1] for q in np.linspace(0, math.tau, 9)[:-1]]
	def dish(u, v, w): r = math.hypot(u, v); return Vector((h * 0.60 - 0.030 * float(np.interp(r, [0.05, 0.075, 0.10, 0.135, 0.155], [0.0, 0.1, 0.9, 1.0, 0.0])) + w, u, v))
	d = bend(flat(arc((0, 0), 0.160, 0, 360, 32)[:-1], holes + [arc((0, 0), 0.050, 0, 360, 16)[:-1]], t=0.008, bev=0.002, gap=0, res=0), dish); 
	fn = BENT.pop(d.name); 
	for v in d.vertices: v.co = fn(*v.co)
	emit(part, turn(fixed(d)), col, 0.42, PLAIN, 45)
	emit(part, turn(lathe([(h * 0.2, 0.17), (h * 0.2, 0.0)], 20)), BLACK, 0.9, PLAIN); emit(part, turn(lathe([(h * 0.60, 0.056), (h * 0.80, 0.050), (h * 0.86, 0.046), (h * 0.98, 0.034), (h * 1.0, 0.028), (h * 1.0, 0.0)], 18)), GREY, 0.5, METAL, 30)
	for q in np.linspace(0, math.tau, 7)[:-1]: emit(part, turn(lathe([(h * 0.58, 0.011), (h * 0.74, 0.010), (h * 0.76, 0.0)], 6, (0, 0.074 * math.cos(q), 0.074 * math.sin(q)))), STEEL, 0.4, METAL, 30)
wheel("wheel")
wheel("body", (0.20, REAR - 0.155, 1.03), -1, "y", True); emit("body", tube([(0.20, REAR, 1.03), (0.20, REAR - 0.10, 1.03)], 0.06, 10), BLACK, 0.7, PLAIN)

# ------------------------------------------------------------------ inside
emit("inside", box((0, -0.70, 0.690), (1.58, 3.34, 0.016), 0.003, 1), (0.055, 0.053, 0.050), 0.85, RUBBER)
emit("inside", box((0, 0.955, 0.93), (1.56, 0.03, 0.50), 0.004, 1), DARK, 0.85, PLAIN)
for s in (-1, 1): emit("inside", box((s * 0.70, -AX, 0.83), (0.22, 1.06, 0.27), 0.05, 3), (0.055, 0.053, 0.050), 0.85, RUBBER)
emit("inside", box((0, 0.785, 1.075), (1.52, 0.31, 0.22), 0.05, 3, shape=lambda x, y, z: (x, y + (0.06 if z < 0 and y < 0 else 0), z)), (0.050, 0.048, 0.044), 0.72, PLAIN)
emit("inside", box((0.40, 0.70, 1.205), (0.36, 0.17, 0.09), 0.035, 3), (0.040, 0.038, 0.036), 0.75, PLAIN)
for x in (0.32, 0.46): emit("inside", lathe([(0, 0.0), (0, 0.045), (-0.008, 0.052)], 18, (x, 0.612, 1.195), "y", -1), (0.012, 0.012, 0.012), 0.25, PLAIN); emit("inside", box((x, 0.606, 1.205), (0.004, 0.004, 0.05), 0.001, 1, ("Y", 35)), (0.6, 0.6, 0.55), 0.5, PLAIN)
for x in (-0.60, -0.08, 0.08, 0.64): emit("inside", box((x, 0.628, 1.12), (0.12, 0.012, 0.055), 0.008, 1), BLACK, 0.5, PLAIN); [emit("inside", box((x, 0.620, 1.102 + i * 0.018), (0.108, 0.006, 0.005), 0.001, 1), GREY, 0.5, PLAIN) for i in range(3)]
emit("inside", box((0.0, 0.655, 1.03), (0.24, 0.04, 0.075), 0.008, 1), (0.014, 0.014, 0.014), 0.4, PLAIN); emit("inside", box((0.0, 0.634, 1.035), (0.10, 0.004, 0.030), 0.002, 1), (0.05, 0.10, 0.07), 0.2, PLAIN)
emit("inside", tube(path([(-0.62, 0.64, 1.155), (-0.62, 0.59, 1.165), (-0.30, 0.59, 1.165), (-0.30, 0.64, 1.155)], 0.03), 0.012, 8), DARK, 0.5, PLAIN)      # grab bar
emit("inside", box((0.0, 0.40, 0.76), (0.24, 0.72, 0.15), 0.04, 2), (0.045, 0.043, 0.040), 0.8, PLAIN)
for x, y, l in ((0.02, 0.50, 0.30), (0.09, 0.42, 0.20)): emit("inside", tube([(x, y, 0.80), (x + 0.01, y - 0.05, 0.80 + l)], 0.009, 6), STEEL, 0.4, METAL); emit("inside", lathe([(-0.03, 0.0), (-0.026, 0.018), (0, 0.027), (0.022, 0.020), (0.030, 0.0)], 12, (x + 0.01, y - 0.05, 0.82 + l), "z"), BLACK, 0.4, PLAIN)
emit("inside", box((-0.13, 0.62, 0.95), (0.06, 0.04, 0.13), 0.012, 2), BLACK, 0.5, PLAIN)      # radio handset and its cord
emit("inside", tube([(-0.13, 0.62, 0.89), (-0.12, 0.56, 0.80), (-0.06, 0.60, 0.86), (-0.02, 0.65, 0.99)], 0.005, 5), BLACK, 0.6, PLAIN)
emit("inside", tube([(0.40, 0.80, 1.02), (0.40, 0.60, 1.115)], 0.030, 8), DARK, 0.6, PLAIN); [emit("inside", tube([(0.40, 0.65, 1.10), (0.40 + q * 0.17, 0.60, 1.13)], 0.008, 6), BLACK, 0.5, PLAIN) for q in (-1, 1)]
for x in (0.30, 0.40, 0.52): emit("inside", box((x, 0.80, 0.82), (0.05, 0.015, 0.075), 0.005, 1, ("X", 30)), BLACK, 0.8, RUBBER)
emit("inside", box((0.0, 0.66, 1.885), (0.24, 0.02, 0.06), 0.012, 2), DARK, 0.5, PLAIN); emit("inside", box((0.0, 0.649, 1.885), (0.22, 0.003, 0.045), 0.001, 1), (0.6, 0.64, 0.66), 0.04, METAL)
for x in (-0.38, 0.38): emit("inside", box((x, 0.60, 1.93), (0.38, 0.14, 0.018), 0.008, 2, ("X", 6)), BEIGE, 0.8, PLAIN)
def seat(x, y, z, wd=0.50):
	"""Canvas covered seat, facing forward; z is the top of the cushion."""
	c = (*KHAKI,); k = CLOTH
	emit("inside", box((x, y + 0.02, z - 0.065), (wd, 0.50, 0.13), 0.050, 3), c, 0.95, k); emit("inside", box((x, y + 0.02, z - 0.012), (wd * 0.60, 0.44, 0.045), 0.022, 3), c, 0.95, k)
	bk = lambda px, py, pz: (px, py - (pz + 0.31) * 0.20, pz)
	emit("inside", box((x, y - 0.225, z + 0.27), (wd * 0.96, 0.125, 0.62), 0.050, 4, shape=bk), c, 0.95, k); emit("inside", box((x, y - 0.170, z + 0.24), (wd * 0.58, 0.05, 0.46), 0.024, 3, shape=lambda a, b, d: (a, b - (d + 0.23) * 0.20, d)), c, 0.95, k)
	for q in (-0.06, 0.06): emit("inside", tube([(x + q, y - 0.335, z + 0.55), (x + q, y - 0.345, z + 0.63)], 0.007, 6), STEEL, 0.3, METAL)
	emit("inside", box((x, y - 0.350, z + 0.685), (0.26, 0.085, 0.16), 0.040, 3), c, 0.95, k)
	emit("inside", box((x, y - 0.355, z + 0.30), (wd * 0.7, 0.012, 0.26), 0.006, 1, ("X", 11)), (0.16, 0.125, 0.07), 0.95, k)      # pocket on the back
	for q in (-1, 1): emit("inside", box((x + q * (wd / 2 - 0.05), y, (z - 0.13 + FLOOR) / 2), (0.035, 0.42, z - 0.13 - FLOOR + 0.01), 0.005, 1), DARK, 0.6, METAL)
SEATS = [(0.40, 0.14, 1.00), (-0.40, 0.14, 1.00), (0.43, -0.97, 1.06), (-0.43, -0.97, 1.06), (0.33, -1.90, 1.06), (-0.33, -1.90, 1.06)]
for i, q in enumerate(SEATS): seat(*q, 0.46 if i > 3 else 0.50)
for s in (-1, 1):
	emit("inside", tube(path([(s * 0.40 - 0.2, -0.235, 1.02), (s * 0.40 - 0.2, -0.29, 1.52), (s * 0.40 + 0.2, -0.29, 1.52), (s * 0.40 + 0.2, -0.235, 1.02)], 0.05), 0.013, 8), DARK, 0.5, METAL)      # hand rail for those behind
emit("inside", box((0.0, -1.98, 0.83), (0.17, 0.46, 0.26), 0.02, 2), (0.05, 0.13, 0.22), 0.5, PLAIN); emit("inside", box((0.0, -1.98, 0.975), (0.18, 0.48, 0.035), 0.014, 2), WHITE, 0.5, PLAIN)      # cool box
emit("inside", box((-0.52, 0.80, 1.215), (0.22, 0.15, 0.03), 0.008, 1, ("Z", 12)), (0.42, 0.40, 0.33), 0.9, PLAIN)      # a map on the dashboard
# steering wheel, in its own frame: turns round z, faces +z
emit("steer", tube([(0.188 * math.cos(a), 0.188 * math.sin(a), 0) for a in np.linspace(0, math.tau, 33)[:-1]], 0.0135, 8, closed=True), BLACK, 0.55, PLAIN)
emit("steer", lathe([(-0.05, 0.03), (-0.02, 0.062), (0.0, 0.058), (0.008, 0.04), (0.010, 0.0)], 18, (0, 0, -0.015), "z"), DARK, 0.6, PLAIN)
for a in (90 + 118, 90 - 118, 270 - 180): q = math.radians(a); emit("steer", tube([(0.04 * math.cos(q), 0.04 * math.sin(q), -0.025), (0.182 * math.cos(q), 0.182 * math.sin(q), 0)], 0.011, 6), DARK, 0.6, PLAIN)

# ------------------------------------------------------------------ light that reaches each point, then write
def merged(part):
	q = parts[part]; return [np.concatenate([e[i] for e in q]) for i in range(4)]
data = {p: merged(p) for p in parts}
solid = np.concatenate([data[p][0] for p in ("body", "inside")]); base = len(solid); gnd = np.array([[-8, -8, 0], [8, -8, 0], [8, 8, 0], [-8, 8, 0]], np.float32)
polys = [(i, i + 1, i + 2) for i in range(0, base, 3)] + [(base, base + 1, base + 2, base + 3)]
tree = BVHTree.FromPolygons([tuple(map(float, p)) for p in solid] + [tuple(map(float, p)) for p in gnd], polys)
rng = np.random.default_rng(4); K = 28
g = (np.arange(K) + 0.5) / K; ph = np.arange(K) * 2.399963; dirs = np.stack([np.sqrt(g) * np.cos(ph), np.sqrt(g) * np.sin(ph), np.sqrt(1 - g)], 1)      # cosine weighted
def openness(pos, nor):
	out = np.empty(len(pos), np.float32)
	for i in range(len(pos)):
		n = Vector(nor[i].tolist()); t = n.orthogonal().normalized(); b = n.cross(t); o = Vector(pos[i].tolist()) + n * 0.004; hit = 0.0
		for d in dirs:
			q = tree.ray_cast(o, t * d[0] + b * d[1] + n * d[2], 1.3)
			if q[0] is not None: hit += 1.0 - min(q[3] / 1.3, 1.0) ** 1.5
		out[i] = 1.0 - hit / K
	return out
for p, (co, no, c, u) in data.items():
	key = np.round(np.concatenate([co * 5000, no * 100, c * 500, u * 200], 1)).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
	co, no, c, u = co[first], no[first], c[first].copy(), u[first]
	if p in ("body", "inside"): c[:, 3] = openness(co, no)
	ix = inv.reshape(-1, 3); ix = ix[(ix[:, 0] != ix[:, 1]) & (ix[:, 1] != ix[:, 2]) & (ix[:, 0] != ix[:, 2])]
	g3 = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1).astype("<f4")      # to the game: y up, -z forward
	with open(os.path.join(OUT, "car_%s.bin" % p), "wb") as f:
		f.write(struct.pack("<II", len(co), ix.size)); f.write(g3(co).tobytes()); f.write(g3(no).tobytes()); f.write(c.astype("<f4").tobytes()); f.write(u.astype("<f4").tobytes()); f.write(ix[:, ::-1].astype("<i4").tobytes())
	print("PART %-7s %6d triangles %6d points" % (p, len(ix), len(co)))

src = open(os.path.abspath(__file__)).read().split("\n")
if "count" in sys.argv:
	for l, n in sorted(tris.items(), key=lambda q: -q[1])[:26]: print("%6d line %d: %s" % (n, l, src[l - 1].strip()[:110]))
