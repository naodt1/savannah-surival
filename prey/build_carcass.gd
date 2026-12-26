extends SceneTree
## What lies under the skin. For every animal: its body with the place at rest stored in every point, and a skeleton cut to its measure.
## Run: godot --headless --path . --script res://prey/build_carcass.gd [-- names]
const ALL := ["wildebeest", "buffalo", "zebra", "impala", "warthog", "hyena", "elephant", "giraffe", "rhino", "leopard", "cheetah", "cattle"]
var V := PackedVector3Array(); var N := PackedVector3Array(); var X := PackedInt32Array(); var B := PackedInt32Array(); var W := PackedFloat32Array()
var skin_v: PackedVector3Array; var skin_b: PackedInt32Array; var skin_w: PackedFloat32Array; var trunk: PackedInt32Array      # points of the trunk only
var id := {}; var rest := {}; var tip := {}; var L := 1.0; var cz := 0.0; var wide := 0.3; var slices: Array = []; var per := 4
func _init() -> void:
	var only := OS.get_cmdline_user_args(); for nm: String in ALL: if only.is_empty() or nm in only: _one(nm)
	quit()
func _one(nm: String) -> void:
	V.clear(); N.clear(); X.clear(); B.clear(); W.clear(); id.clear(); rest.clear(); tip.clear(); slices.clear(); trunk = PackedInt32Array()
	var sk: Skeleton3D = load("res://prey/%s.scn" % nm).instantiate(); var body: MeshInstance3D = sk.get_node("Body"); var m: ArrayMesh = body.mesh; var a := m.surface_get_arrays(0)
	for i in sk.get_bone_count(): var n := sk.get_bone_name(i); id[n] = i; rest[n] = sk.get_bone_global_rest(i).origin; tip[n] = sk.get_bone_meta(i, "tail")
	skin_v = a[Mesh.ARRAY_VERTEX]; skin_b = a[Mesh.ARRAY_BONES]; skin_w = a[Mesh.ARRAY_WEIGHTS]; per = skin_b.size() / skin_v.size()
	if a[Mesh.ARRAY_CUSTOM0] == null:
		var c := PackedFloat32Array(); c.resize(skin_v.size() * 4)
		for i in skin_v.size(): c[i * 4] = skin_v[i].x; c[i * 4 + 1] = skin_v[i].y; c[i * 4 + 2] = skin_v[i].z
		a[Mesh.ARRAY_CUSTOM0] = c
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); im.generate_lods(60.0, 25.0, [])
	cz = rest.chest.z; L = rest.pelvis.z - cz; _measure(); _skeleton(nm)
	var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = V; b[Mesh.ARRAY_NORMAL] = N; b[Mesh.ARRAY_INDEX] = X; b[Mesh.ARRAY_BONES] = B; b[Mesh.ARRAY_WEIGHTS] = W; var c0 := PackedFloat32Array(); for v in V: c0.append_array([v.x, v.y, v.z, 0.0])
	b[Mesh.ARRAY_CUSTOM0] = c0; var bones := ArrayMesh.new(); bones.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var k := _at(0.55); var out := im.get_mesh(); var ch: Vector3 = rest.neck1.lerp(rest.head, 0.62)
	out.set_meta("trunk", Vector4(cz, L, wide, rest.neck1.z)); out.set_meta("tall", Vector2(k[1], k[0])); out.set_meta("throat", _under(ch)); out.set_meta("muzzle", tip.head)
	print(nm, " skin ", error_string(ResourceSaver.save(out, "res://prey/carcass/%s_skin.res" % nm, ResourceSaver.FLAG_COMPRESS)), ", bones ", error_string(ResourceSaver.save(bones, "res://prey/carcass/%s_bones.res" % nm, ResourceSaver.FLAG_COMPRESS)), " ", V.size(), " points; half width ", snappedf(wide, 0.01), " belly ", snappedf(k[1], 0.01), " back ", snappedf(k[0], 0.01)); sk.free()
## The underside of the neck, where the lion holds on.
func _under(p: Vector3) -> Vector3:
	var best := p; var lo := INF
	for i in skin_v.size(): var v := skin_v[i]; if absf(v.z - p.z) < 0.05 and absf(v.x) < 0.05 and v.y > p.y - 0.45 * L - 0.25 and v.y < p.y and v.y < lo: lo = v.y; best = v
	return best
## Back, belly and width of the trunk, slice by slice. Legs do not count.
func _measure() -> void:
	var ok := [id.chest, id.spine1, id.spine2, id.pelvis]
	for i in skin_v.size():
		var w := 0.0; for j in per: if skin_b[i * per + j] in ok: w += skin_w[i * per + j]
		if w > 0.6: trunk.append(i)
	wide = 0.0
	for s in 21:
		var t := -0.4 + s * 0.09; var z := cz + t * L; var ys := PackedFloat32Array(); var xs := PackedFloat32Array()
		for i in trunk: var v := skin_v[i]; if absf(v.z - z) < 0.075 * L + 0.01: ys.append(v.y); xs.append(absf(v.x))
		if ys.size() < 12: slices.append(null); continue
		ys.sort(); xs.sort(); slices.append([ys[int(ys.size() * 0.985)], ys[int(ys.size() * 0.02)], xs[int(xs.size() * 0.95)]])
	for i in slices.size():      # hidden behind the shoulder: take the neighbour's
		if slices[i] == null:
			for d in 20:
				var q = slices[clampi(i + d, 0, 20)]
				if q == null: q = slices[clampi(i - d, 0, 20)]
				if q != null: slices[i] = q; break
		if slices[i] == null: slices[i] = [rest.chest.y + 0.2, rest.chest.y - 0.3, 0.2]
	for i in range(5, 14): wide = maxf(wide, slices[i][2])
	var sm := []
	for i in slices.size():
		var u := [0.0, 0.0, 0.0]
		for q in 3: for d in [-1, 0, 1]: u[q] += float(slices[clampi(i + d, 0, 20)][q]) / 3.0
		sm.append(u)
	slices = sm
func _at(t: float) -> Array:
	var f := clampf((t + 0.4) / 0.09, 0.0, 19.99); var i := int(f); var u: Array = slices[i]; var w: Array = slices[i + 1]; var k := f - i; return [lerpf(u[0], w[0], k), lerpf(u[1], w[1], k), lerpf(u[2], w[2], k)]
# ---------------------------------------------------------------- bones
var _bone := -1
func _point(p: Vector3, n: Vector3) -> void:
	V.append(p); N.append(n)
	if _bone >= 0: B.append_array([_bone, 0, 0, 0]); W.append_array([1.0, 0.0, 0.0, 0.0]); return
	var best := trunk[0]; var bd := INF
	for i in trunk: var d := skin_v[i].distance_squared_to(p); if d < bd: bd = d; best = i
	var ok := [id.chest, id.spine1, id.spine2, id.pelvis]; var sum := 0.0      # never the legs: a rib stays with the trunk
	for j in 4: if skin_b[best * per + j] in ok: sum += skin_w[best * per + j]
	for j in 4: var on: bool = skin_b[best * per + j] in ok; B.append(skin_b[best * per + j] if on else 0); W.append(skin_w[best * per + j] / maxf(sum, 0.01) if on else 0.0)
## A tube along a line of points; r gives how thick it is across and along the flat side.
func _tube(line: Array, r: Array, flat := 1.0, across := Vector3.BACK, sides := 7) -> void:
	var base := V.size(); var n := line.size()
	for i in n:
		var d: Vector3 = (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized(); var x := (across - d * across.dot(d)).normalized(); if x.length() < 0.5: x = (Vector3.UP - d * d.y).normalized()
		var y := d.cross(x)
		for s in sides: var a := TAU * s / sides; var o := x * cos(a) * flat + y * sin(a); _point(line[i] + o * float(r[i]), (x * cos(a) / flat + y * sin(a)).normalized())
	for i in n - 1:
		for s in sides: var p := base + i * sides + s; var q := base + i * sides + (s + 1) % sides; X.append_array([p, p + sides, q, q, p + sides, q + sides])
	for e in [0, n - 1]:
		var c := V.size(); var d: Vector3 = (line[0] - line[1]).normalized() if e == 0 else (line[n - 1] - line[n - 2]).normalized(); _point(line[e] + d * float(r[e]) * 0.4, d)
		for s in sides: var p: int = base + e * sides + s; var q: int = base + e * sides + (s + 1) % sides; X.append_array([c, p, q] if e == 0 else [c, q, p])
func _long(a: Vector3, b: Vector3, r: float, bone: String) -> void:      # thick at both ends, like every long bone
	_bone = id[bone]; var l := []; var w := []
	for i in 11: var t := i / 10.0; l.append(a.lerp(b, t)); w.append(r * (0.62 + 0.75 * pow(absf(t - 0.5) * 2.0, 3.0)) * (0.55 if i == 0 or i == 10 else 1.0))
	_tube(l, w, 1.0, Vector3.BACK, 8); _bone = -1
func _skeleton(_nm: String) -> void:
	var k: float = L / 0.62 * 0.5 + rest.chest.y / 1.14 * 0.5; var ribs := 13
	for i in ribs:
		var q := i / float(ribs - 1); var t := lerpf(-0.24, 0.74, q)
		for side: float in [-1.0, 1.0]:
			var line := []; var w := []; var far := lerpf(2.80, 2.0, smoothstep(0.45, 1.0, q)); var steps := 13
			for j in steps:
				var u := j / float(steps - 1); var a := lerpf(0.16, far, u); var tz := t + 0.20 * u * u + 0.03 * u; var c := _at(tz); var h: float = (c[0] - c[1]) * 0.5; var y0: float = (c[0] + c[1]) * 0.5; var wd: float = minf(c[2], wide)
				line.append(Vector3(side * wd * 0.82 * pow(sin(a), 0.72), y0 + h * 0.80 * cos(a) * (1.0 if a < 1.57 else 0.98), cz + tz * L)); w.append(0.0100 * k * (1.25 if j < 2 else 1.0) * lerpf(1.0, 0.72, u))
			_tube(line, w, 1.75, Vector3.BACK, 6)
	var st := []; var sw := []
	for j in 9: var t := lerpf(-0.30, 0.50, j / 8.0); var c := _at(t); st.append(Vector3(0, lerpf(c[0], c[1], 0.905), cz + t * L)); sw.append(0.020 * k * (0.6 if j == 0 or j == 8 else 1.0))
	_tube(st, sw, 0.6, Vector3.UP, 7)
	# the spine: one vertebra after the other, each with a spike upwards and wings to the sides
	var n := 24
	for i in n:
		var t := lerpf(-0.38, 1.36, i / float(n - 1)); var c := _at(t); var high: float = lerpf(0.30, 0.13, smoothstep(-0.2, 0.55, t)) * (c[0] - c[1]) * 0.62; var y: float = c[0] - high - 0.012 * k; var z := cz + t * L; var s := L * 1.74 / n
		var o := Vector3(0, y - 0.012 * k, z); _tube([o - Vector3(0, 0, s * 0.42), o - Vector3(0, 0, s * 0.18), o + Vector3(0, 0, s * 0.18), o + Vector3(0, 0, s * 0.42)], [0.030 * k, 0.022 * k, 0.022 * k, 0.030 * k], 1.0, Vector3.RIGHT, 8)
		_tube([o + Vector3(0, 0.015 * k, 0), o + Vector3(0, high * 0.55, s * 0.12), o + Vector3(0, high * 0.93, s * 0.26)], [0.010 * k, 0.008 * k, 0.010 * k], 2.1, Vector3.BACK, 6)
		if t > 0.62 and t < 1.1: for side: float in [-1.0, 1.0]: _tube([o + Vector3(side * 0.02 * k, 0, 0), o + Vector3(side * 0.095 * k, 0.004 * k, 0.012 * k)], [0.008 * k, 0.006 * k], 2.0, Vector3.BACK, 6)
	# pelvis, shoulder blades and the long bones
	var pc := _at(1.02)
	for sd: String in ["L", "R"]:
		var side := -1.0 if sd == "L" else 1.0; var hip: Vector3 = rest["femur_" + sd]; var sac := Vector3(side * 0.02 * k, pc[0] - 0.10 * (pc[0] - pc[1]), cz + 1.05 * L); var wing := Vector3(side * wide * 0.62, sac.y - 0.05 * k, cz + 0.93 * L)
		_bone = id.pelvis; _tube([sac, wing.lerp(sac, 0.35), wing], [0.026 * k, 0.034 * k, 0.026 * k], 1.8, Vector3.UP, 8); _tube([wing, wing.lerp(hip, 0.5), hip], [0.030 * k, 0.020 * k, 0.034 * k], 1.4, Vector3.UP, 8)
		var seat := Vector3(side * wide * 0.32, hip.y - 0.02 * k, hip.z + 0.24 * L); _tube([hip, seat], [0.026 * k, 0.034 * k], 1.3, Vector3.UP, 8); _bone = -1
		var hum: Vector3 = rest["humerus_" + sd]; var top := Vector3(side * wide * 0.52, _at(-0.05)[0] - 0.10 * (pc[0] - pc[1]), cz - 0.02 * L); _bone = id.chest
		var out := Vector3(side * wide * 0.66, 0, 0); var low := Vector3(out.x * 0.85, hum.y + 0.02 * k, hum.z); var mid := low.lerp(top, 0.5); mid.x = out.x; _tube([low, low.lerp(mid, 0.5) + Vector3(side * 0.01, 0, 0), mid, mid.lerp(top, 0.6), top], [0.022 * k, 0.019 * k, 0.034 * k, 0.050 * k, 0.040 * k], 0.24, Vector3.RIGHT, 8); _bone = -1
		_long(low, rest["forearm_" + sd], 0.030 * k, "humerus_" + sd); _long(rest["forearm_" + sd], rest["hand_" + sd], 0.024 * k, "forearm_" + sd)
		_long(hip, rest["tibia_" + sd], 0.033 * k, "femur_" + sd); _long(rest["tibia_" + sd], rest["foot_" + sd], 0.025 * k, "tibia_" + sd)
