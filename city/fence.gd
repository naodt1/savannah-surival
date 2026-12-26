class_name Fence
extends Node3D
## The park fence: posts, live wires over a mesh, a mown strip with the patrol track, and the gates with their ranger house.
const HIGH := 2.25; const GAP := 5.0
const P = preload("res://city/shapes.gd")
var city: City
var line := PackedVector2Array(); var gate_at: Array[Vector2] = []
var _near := {}                        # 32 m cells: which pieces of the fence are close
func trace() -> void:
	line = city.fence.duplicate()
	if line.size() < 2: return
	if city.close_ends:
		for i in 2:                        # the open ends run on, straight out to the edge of the land
			var p := line[0]; var out := outward(p); var wide := absf(out.x) > absf(out.y); var d := Vector2(signf(out.x), 0) if wide else Vector2(0, signf(out.y)); var t := city.half - absf(p.x if wide else p.y)
			if t > 2.0: line.insert(0, p + d * t)
			line.reverse()
	for g in city.gates:
		var at := Vector2(g.x, g.y); var best := at; var bd := INF
		for i in line.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])
			if q.distance_to(at) < bd: bd = q.distance_to(at); best = q
		gate_at.append(best)
	for i in line.size() - 1:
		var l := line[i].distance_to(line[i + 1])
		for k in int(l / 12.0) + 2:
			var c := Vector2i((line[i].lerp(line[i + 1], minf(k * 12.0 / l, 1.0)) / 32.0).floor())
			for j in 9:
				var q := c + Vector2i(j % 3 - 1, j / 3 - 1)
				if not _near.has(q): _near[q] = []
				if i not in _near[q]: _near[q].append(i)
## Metres to the fence (below zero inside the park) and the way out of the park there.
func side(p: Vector2) -> Vector3:
	var f := city.fence; var best := INF; var o := Vector3.ZERO
	for i in f.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, f[i], f[i + 1]); var d := q.distance_squared_to(p)
		if d >= best: continue
		best = d; var n := (f[i + 1] - f[i]).orthogonal().normalized()
		if n.dot(f[i].lerp(f[i + 1], 0.5)) < 0.0: n = -n
		o = Vector3(sqrt(d) * (1.0 if n.dot(p - q) >= 0.0 else -1.0), n.x, n.y)
	return o
func outward(p: Vector2) -> Vector2: var s := side(p); return Vector2(s.y, s.z)
func mown(x: float, z: float) -> float:
	var near: Variant = _near.get(Vector2i(floori(x / 32.0), floori(z / 32.0)))
	if near == null: return 0.0
	var p := Vector2(x, z); var d := INF
	for i: int in near: d = minf(d, Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p))
	return smoothstep(7.4, 5.6, d)

func build() -> void:
	if line.size() < 2: return
	var wire := city.mat("wire"); var town := city.mat("town"); var s := P.new(); var wood := P.wall(Color(0.40, 0.34, 0.26), P.THATCH)
	s.prism(P.round2(0.075, 6), -0.5, P.round2(0.065, 6), HIGH + 0.12, wood, wood, true)
	for k in 6: s.box(Vector3(0, 1.17 + k * 0.19, 0.085), Vector3(0.035, 0.05, 0.05), P.wall(Color(0.75, 0.74, 0.70)))
	var post := s.mesh(); s = P.new(); s.prism(P.round2(0.13, 7), -0.6, P.round2(0.12, 7), HIGH + 0.25, wood, wood, true); s.beam(Vector3(0.1, HIGH * 0.8, 0), Vector3(2.3, -0.1, 0), 0.11, wood); s.beam(Vector3(-0.1, HIGH * 0.8, 0), Vector3(-2.3, -0.1, 0), 0.11, wood); var strong := s.mesh()
	s = P.new(); var w0 := P.wall(Color.WHITE); var up := [Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1)]
	s.quad(Vector3.ZERO, Vector3(1, 0, 0), Vector3(1, HIGH, 0), Vector3(0, HIGH, 0), up, [Vector2(0, 0), Vector2(4, 0), Vector2(4, HIGH), Vector2(0, HIGH)], w0); var panel := s.mesh()
	var sb := StaticBody3D.new(); sb.collision_layer = 2; sb.collision_mask = 0; add_child(sb)
	var posts := []; var strongs := []; var panels := []; var n := 0; var from := line[0]
	for i in line.size() - 1:
		var a := line[i]; var b := line[i + 1]; var k := maxi(roundi(a.distance_to(b) / 4.0), 1); var yaw := atan2(-(b - a).y, (b - a).x)
		if outward(a.lerp(b, 0.5)).dot(Vector2(sin(yaw), cos(yaw))) > 0.0: yaw += PI      # insulators on the park side
		for j in k:
			var p := a.lerp(b, j / float(k)); var q := a.lerp(b, (j + 1.0) / k); var p3 := Vector3(p.x, city.world.ground(p.x, p.y), p.y); var q3 := Vector3(q.x, city.world.ground(q.x, q.y), q.y); var gate := false
			for g in gate_at: gate = gate or g.distance_to(p.lerp(q, 0.5)) < GAP + 0.6
			var clear := true; for g in gate_at: clear = clear and g.distance_to(p) > GAP + 0.5
			if clear: (strongs if j == 0 or n % 16 == 8 else posts).append(Transform3D(Basis(Vector3.UP, yaw), p3))
			if not gate: panels.append(Transform3D(Basis(q3 - p3, Vector3.UP, Vector3(-(q3 - p3).z, 0, (q3 - p3).x).normalized()), p3))
			n += 1
			if n % 6 == 0 or j == k - 1: _block(sb, from, q); from = q
			if n % 32 == 0: _hang(post, posts, strong, strongs, panel, panels, town, wire); await city._breathe()
	_hang(post, posts, strong, strongs, panel, panels, town, wire); await _strip()
	for g in gate_at: _gate(g); await city._breathe()
func _hang(post: Mesh, posts: Array, strong: Mesh, strongs: Array, panel: Mesh, panels: Array, town: Material, wire: Material) -> void:
	if not posts.is_empty(): city.many(post, posts, town, 520.0, 0.0, true, self)
	if not strongs.is_empty(): city.many(strong, strongs, town, 520.0, 0.0, true, self)
	if not panels.is_empty(): city.many(panel, panels, wire, 330.0, 0.0, false, self)
	posts.clear(); strongs.clear(); panels.clear()
## Something solid along the wires, four metres high: nobody runs through or jumps over.
func _block(sb: StaticBody3D, a: Vector2, b: Vector2) -> void:
	var c := CollisionShape3D.new(); var x := BoxShape3D.new(); var m := a.lerp(b, 0.5); var h := maxf(city.world.ground(a.x, a.y), city.world.ground(b.x, b.y)); x.size = Vector3(a.distance_to(b) + 1.0, 10.0, 1.3)
	c.shape = x; c.position = Vector3(m.x, h - 1.0, m.y); c.rotation.y = atan2(-(b - a).y, (b - a).x); sb.add_child(c)
## The strip is cut short: it lies on the drawn ground, seven metres to each side, with the wheel tracks inside the park.
func _strip() -> void:
	var at := PackedVector2Array()
	for i in line.size() - 1:
		var k := maxi(int(line[i].distance_to(line[i + 1]) / 3.0), 1)
		for j in k: at.append(line[i].lerp(line[i + 1], j / float(k)))
	at.append(line[-1]); var side_of := 1.0 if outward(at[1]).dot((at[1] - at[0]).orthogonal()) > 0.0 else -1.0
	for part in range(0, at.size() - 1, 24): city.one(ribbon(at, part, mini(part + 24, at.size() - 1), [-8.0, -5.8, -4.4, -2.8, -1.2, 1.0, 3.4, 5.8, 8.0], side_of, func(p: Vector2, _o: float, _i: int) -> float: return city.world.ground(p.x, p.y) + 0.035), city.mat("strip"), 300.0, 0.0, false, self); await city._breathe()
## A band along a line of points; `across`: metres to the side for every column of corners. UV: metres across, metres along.
func ribbon(at: PackedVector2Array, from: int, to: int, across: Array, side_of: float, height: Callable) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var e := across.size(); var s := 0.0; for i in from: s += at[i].distance_to(at[i + 1])
	for i in range(from, to + 1):
		var d := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized().orthogonal() * side_of
		if i > from: s += at[i].distance_to(at[i - 1])
		for o: float in across: var p := at[i] + d * o; v.append(Vector3(p.x, height.call(p, o, i), p.y)); uv.append(Vector2(o, s))
	n.resize(v.size())
	for j in to - from + 1:
		for i in e:
			var u := (v[j * e + mini(i + 1, e - 1)] - v[j * e + maxi(i - 1, 0)]).cross(v[mini(j + 1, to - from) * e + i] - v[maxi(j - 1, 0) * e + i]).normalized(); var o := j * e + i; n[o] = u if u.y > 0.0 else -u
			if i < e - 1 and j < to - from: ix.append_array([o, o + e, o + 1, o + 1, o + e, o + e + 1] if side_of < 0.0 else [o, o + 1, o + e, o + 1, o + e + 1, o + e])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

# ---------------------------------------------------------------- the gates
## Steel gates between two stone pillars, a boom behind them, a small ranger house and a roof for the waiting cars, both thatched. Local -z leads out of the park.
var doors: Array = []
## Opens a gate: 0 shut, 1 wide open.
func swing(i: int, much: float) -> void:
	var a := smoothstep(0.0, 1.0, much); doors[i][0].rotation.y = 1.72 * a; doors[i][1].rotation.y = -1.72 * a; doors[i][2].rotation.z = -1.4 * a
func _gate(g: Vector2) -> void:
	var out := outward(g); var s := P.new(); var stone := P.wall(Color(0.36, 0.30, 0.24), P.STONE); var plaster := P.wall(Color(0.60, 0.50, 0.36), P.PLAIN); var thatch := P.wall(Color(0.34, 0.26, 0.15), P.THATCH); var steel := P.wall(Color(0.10, 0.15, 0.09)); var wood := P.wall(Color(0.20, 0.13, 0.08))
	for x in [-5.2, 5.2]: s.box(Vector3(x, -0.6, 0), Vector3(0.9, 3.5, 0.9), stone, P.wall(Color(0.45, 0.42, 0.37))); s.box(Vector3(x, 2.9, 0), Vector3(1.15, 0.18, 1.15), P.wall(Color(0.45, 0.42, 0.37)))
	var parts := []                            # what moves: two leaves that swing out, and the boom
	for k in [-1.0, 1.0]:
		var d := P.new(); var h: float = k * 4.7
		for y in [0.15, 1.1, 2.05]: d.beam(Vector3(k * 0.06 - h, y, 0), Vector3(0, y, 0), 0.06, steel)
		for x in 12: d.beam(Vector3(k * (0.06 + x * 0.42) - h, 0.15, 0), Vector3(k * (0.06 + x * 0.42) - h, 2.05, 0), 0.05 if x % 11 else 0.08, steel)
		d.beam(Vector3(k * 0.06 - h, 0.15, 0), Vector3(0, 2.05, 0), 0.05, steel); parts.append([d, Vector3(h, 0, 0)])
	s.box(Vector3(4.3, 0, -9), Vector3(0.35, 1.15, 0.35), P.wall(Color(0.5, 0.5, 0.48)))      # the boom, further out
	var bar := P.new(); parts.append([bar, Vector3(4.3, 1.0, -9)])
	for i in 9: bar.beam(Vector3(0.3 - i * 1.0, 0, 0), Vector3(-0.7 - i * 1.0, 0, 0), 0.09, P.wall(Color(0.62, 0.05, 0.04) if i % 2 else Color(0.8, 0.8, 0.78)))
	# the ranger house beside the way in
	var hc := Vector2(10.0, -8.0); s.box(Vector3(hc.x, -1.0, hc.y), Vector3(6.4, 1.8, 5.4), stone); s.box(Vector3(hc.x, 0.8, hc.y), Vector3(6.2, 2.0, 5.2), plaster); var eave := P.box2(8.6, 7.6, hc); s.prism(eave, 2.55, P.box2(1.6, 0.3, hc), 5.3, thatch, thatch); s.prism(P.box2(8.5, 7.5, hc), 2.42, eave, 2.55, P.wall(Color(0.16, 0.11, 0.06)), null)
	for q in [Vector3(-3.13, 1.0, 0.6), Vector3(-3.13, 1.0, -1.5)]: s.box(Vector3(hc.x + q.x, q.y, hc.y + q.z), Vector3(0.06, 1.15, 1.2), P.wall(Color(0.16, 0.10, 0.06), P.CABIN, 0.6, 3.0, 3))
	s.box(Vector3(hc.x + 0.6, 0.1, hc.y + 2.64), Vector3(1.0, 2.1, 0.08), wood); s.box(Vector3(hc.x - 1.6, 1.1, hc.y + 2.63), Vector3(1.4, 1.0, 0.06), P.wall(Color(0.16, 0.10, 0.06), P.CABIN, 0.7, 3.0, 3))
	for x in [-3.9, 0.0, 3.9]: s.box(Vector3(hc.x + x, -0.3, hc.y + 3.55), Vector3(0.18, 2.9, 0.18), wood)
	# a roof on posts over the waiting place
	hc = Vector2(-9.5, -9.0); for q in [Vector2(-2.4, -3.4), Vector2(2.4, -3.4), Vector2(-2.4, 3.4), Vector2(2.4, 3.4)]: s.box(Vector3(hc.x + q.x, -0.4, hc.y + q.y), Vector3(0.22, 3.0, 0.22), wood)
	s.prism(P.box2(6.6, 8.8, hc), 2.5, P.box2(0.3, 3.0, hc), 4.9, thatch, thatch); s.box(Vector3(hc.x, 0.45, hc.y), Vector3(3.2, 0.1, 0.6), wood)
	s.box(Vector3(5.2, 3.06, 0), Vector3(0.3, 0.3, 0.3), P.wall(Color(1.0, 0.72, 0.38), P.LAMP)); s.box(Vector3(-5.2, 3.06, 0), Vector3(0.3, 0.3, 0.3), P.wall(Color(1.0, 0.72, 0.38), P.LAMP))
	var yaw := atan2(-out.x, -out.y); var m := city.one(s.mesh(), city.mat("town"), 700.0, 0.0, true, self); m.position = Vector3(g.x, city.world.ground(g.x, g.y), g.y); m.rotation.y = yaw
	doors.append(parts.map(func(q: Array) -> Node3D: var i := city.one(q[0].mesh(), city.mat("town"), 700.0, 0.0, true, m); i.position = q[1]; return i))
	for x in [-5.2, 5.2, 6.0]: city.edge.glow(m.transform * Vector3(x, 3.2 if x < 6.0 else 2.2, 0.0 if x < 6.0 else -8.0), Color(1.0, 0.66, 0.32), 0.9)
	var sb := StaticBody3D.new(); sb.collision_layer = 2; m.add_child(sb)
	for q in [[Vector3(10, 1.5, -8), Vector3(6.6, 5, 5.6)], [Vector3(-9.5, 1.5, -9), Vector3(5.2, 5, 7.2)]]: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = q[1]; c.shape = b; c.position = q[0]; sb.add_child(c)
