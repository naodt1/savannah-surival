class_name CityEdge
extends Node3D
## Between the fence and the end of the land: the bypass with its lamps and traffic, pylons, flats, bungalows, sheds and trees.
const P = preload("res://city/shapes.gd")
const ROAD := 62.0                     # the road's middle, metres outside the fence
const CELL := 200.0
var city: City
var r := RandomNumberGenerator.new()
var way := PackedVector2Array(); var deck := PackedFloat32Array(); var out := PackedVector2Array()      # the road every 8 m: place, height, direction away from the park
const EVERY := 8.0
var ways_in: Array[PackedVector2Array] = []      # from each gate out to the road
var _glow := []; var _cells := {}; var _taken := {}
func glow(p: Vector3, c: Color, size: float) -> void: _glow.append([p, c, size])
func build() -> void:
	r.seed = 77
	if city.fence.size() < 2: return
	_path(); await city._breathe()
	await _road(); await _lamps(); await _pylons(); await _houses(); await _trees(); _traffic()
	var x := []; var c := []; var k := []; for g in _glow: x.append(Transform3D(Basis.IDENTITY, g[0])); c.append(g[1]); k.append(Color(g[2], 0, 0))
	var n := city.many(_spark(), x, city.mat("lights", "lights_many", {many = true}), 0.0, 0.0, false, self, c, k); n.custom_aabb = City.EVERYWHERE; city.night_only.append(n)
func _spark() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0), Vector3(0.1, 0.1, 0), Vector3(-0.1, 0.1, 0)]); a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]); a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

# ---------------------------------------------------------------- the bypass
## A smooth line outside the fence that leaves the land at both ends.
func _path() -> void:
	var f := city.fence; var c := Curve2D.new(); var pts := PackedVector2Array(); var side: Array[Vector2] = []
	for i in f.size() - 1: side.append(city.barrier.outward(f[i].lerp(f[i + 1], 0.5)))
	var a := f[0].lerp(f[1], minf(120.0 / f[0].distance_to(f[1]), 0.5)); var b := f[-1].lerp(f[-2], minf(120.0 / f[-1].distance_to(f[-2]), 0.5))
	pts.append_array([a + side[0] * 1100.0, a + side[0] * 420.0 + (f[0] - f[1]).normalized() * 40.0, a + side[0] * (ROAD + 40.0), a.lerp(f[1], 0.12) + side[0] * ROAD])
	for i in range(1, f.size() - 1): var m := (side[i - 1] + side[i]).normalized(); pts.append(f[i] + m * ROAD / maxf(m.dot(side[i]), 0.5))
	pts.append_array([b.lerp(f[-2], 0.12) + side[-1] * ROAD, b + side[-1] * (ROAD + 40.0), b + side[-1] * 420.0 + (f[-1] - f[-2]).normalized() * 40.0, b + side[-1] * 1100.0])
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var ia := minf(pts[i].distance_to(pts[maxi(i - 1, 0)]) * 0.36, 130.0); var ib := minf(pts[i].distance_to(pts[mini(i + 1, pts.size() - 1)]) * 0.36, 130.0); c.add_point(pts[i], -d * ia, d * ib)
	c.bake_interval = EVERY; var l := c.get_baked_length(); var k := int(l / EVERY); var raw := PackedFloat32Array()
	for i in k + 1: way.append(c.sample_baked(minf(i * EVERY, l)))
	for i in way.size():
		var d := (way[mini(i + 1, k)] - way[maxi(i - 1, 0)]).normalized().orthogonal(); if d.dot(city.barrier.outward(way[i])) < 0.0 and i > 60 and i < k - 60: d = -d
		out.append(d); raw.append(maxf(city.land(way[i].x, way[i].y), maxf(city.land(way[i].x + d.x * 12.0, way[i].y + d.y * 12.0), city.land(way[i].x - d.x * 12.0, way[i].y - d.y * 12.0))))
	var s := signf(out[k / 2].dot((way[k / 2 + 1] - way[k / 2]).orthogonal())); for i in way.size(): out[i] = (way[mini(i + 1, k)] - way[maxi(i - 1, 0)]).normalized().orthogonal() * s
	_side = s; var high := PackedFloat32Array()
	for i in raw.size():
		var h := -INF
		for j in range(maxi(i - 4, 0), mini(i + 5, raw.size())): h = maxf(h, raw[j])
		high.append(h)
	for i in raw.size():
		var h := 0.0
		for j in 9: h += high[clampi(i + j - 4, 0, raw.size() - 1)]
		deck.append(h / 9.0 + 0.45)
var _side := 1.0
## Place on the road: metres along it, metres across (outwards), and how high above the tarmac.
func on_road(s: float, across: float, up := 0.0) -> Vector3:
	var t := clampf(s / EVERY, 0.0, way.size() - 1.001); var i := int(t); var f := t - i; var p := way[i].lerp(way[i + 1], f) + out[i].lerp(out[i + 1], f) * across; return Vector3(p.x, lerpf(deck[i], deck[i + 1], f) + up, p.y)
func _heading(s: float) -> Vector2: var i := clampi(int(s / EVERY), 0, way.size() - 2); return (way[i + 1] - way[i]).normalized()
func _road() -> void:
	var h := func(p: Vector2, o: float, i: int) -> float: return deck[i] + (0.22 if absf(o) < 1.7 else 0.0) if absf(o) < 13.0 else city.land(p.x, p.y) - 0.6
	for k in range(0, way.size() - 1, 30): var m := city.one(city.barrier.ribbon(way, k, mini(k + 30, way.size() - 1), [-18.0, -12.8, -2.0, -1.5, 1.5, 2.0, 12.8, 18.0], _side, h), city.mat("road"), 1500.0, 0.0, false, self); m.name = "road%d" % k; await city._breathe()
	for g in city.barrier.gate_at:             # the way in from the bypass to every gate
		var at := PackedVector2Array(); var n := city.barrier.outward(g); var best := 0
		for i in way.size(): if way[i].distance_to(g + n * ROAD) < way[best].distance_to(g + n * ROAD): best = i
		for i in 15: at.append(g.lerp(way[best] - (way[best] - g).normalized() * 12.0, i / 14.0))
		ways_in.append(at); var hh := func(p: Vector2, o: float, i: int) -> float: return lerpf(maxf(city.land(p.x, p.y), city.land(at[i].x, at[i].y)) + 0.10, deck[best] - 0.02, smoothstep(0.6, 1.0, i / 14.0)) if absf(o) < 4.0 else city.land(p.x, p.y) - 0.25
		city.one(city.barrier.ribbon(at, 0, 14, [-5.6, -3.4, 0.0, 3.4, 5.6], 1.0, hh), city.mat("road", "lane", {lane = true}), 700.0, 0.0, false, self)
func _lamps() -> void:
	var s := P.new(); var steel := P.wall(Color(0.42, 0.43, 0.44)); s.prism(P.round2(0.13, 6), 0, P.round2(0.07, 6), 10.0, steel)
	for k in [-1.0, 1.0]: s.beam(Vector3(0, 9.9, 0), Vector3(k * 2.4, 10.5, 0), 0.09, steel); s.box(Vector3(k * 2.8, 10.43, 0), Vector3(1.0, 0.14, 0.32), steel); s.box(Vector3(k * 2.8, 10.38, 0), Vector3(0.8, 0.05, 0.26), P.wall(Color(1.0, 0.70, 0.36), P.LAMP))
	var m := s.mesh(); var x := []; var l := (way.size() - 1) * EVERY; var i := 0; var at := 18.0
	while at < l:
		var h := _heading(at); x.append(Transform3D(Basis(Vector3.UP, atan2(-h.x, -h.y)), on_road(at, 0.0)))
		for k in [-2.8, 2.8]: glow(on_road(at, k, 10.3), Color(1.0, 0.66, 0.30) * 1.1, 2.0)
		at += 36.0; i += 1
		if i % 10 == 0 or at >= l: city.many(m, x, city.mat("town", "houses", {stays = false}), 800.0, 0.0, false, self); x.clear()
	await city._breathe()

# ---------------------------------------------------------------- power line
func _pylons() -> void:
	var s := P.new(); var c := P.wall(Color(0.44, 0.45, 0.46)); var w := [[0.0, 2.3], [7.0, 1.7], [13.0, 1.2], [18.0, 0.8], [23.0, 0.55], [27.0, 0.12]]
	for i in w.size() - 1:
		var a: float = w[i][1]; var b: float = w[i + 1][1]; var y: float = w[i][0]; var z: float = w[i + 1][0]
		for k in 4:
			var p := Vector2.from_angle(PI / 4 + k * PI / 2) * sqrt(2.0); var q := Vector2.from_angle(PI / 4 + (k + 1) * PI / 2) * sqrt(2.0); s.beam(Vector3(p.x * a, y - (0.5 if i == 0 else 0.0), p.y * a), Vector3(p.x * b, z, p.y * b), 0.17, c)
			if i < 4: s.beam(Vector3(p.x * a, y, p.y * a), Vector3(q.x * b, z, q.y * b), 0.09, c); s.beam(Vector3(q.x * a, y, q.y * a), Vector3(p.x * b, z, p.y * b), 0.09, c)
	for y in [15.5, 19.5, 23.5]:
		for k in [-1.0, 1.0]: s.beam(Vector3(0, y + 0.9, 0), Vector3(k * 4.4, y, 0), 0.12, c); s.beam(Vector3(0, y, 0), Vector3(k * 4.4, y, 0), 0.12, c); s.beam(Vector3(k * 4.3, y, 0), Vector3(k * 4.3, y - 1.0, 0), 0.13, P.wall(Color(0.22, 0.13, 0.09)))
	var x := []; var at := 60.0; var l := (way.size() - 1) * EVERY - 60.0
	while at < l:
		var h := _heading(at); var p := on_road(at, 24.0); p.y = city.land(p.x, p.z); x.append(Transform3D(Basis(Vector3.UP, atan2(-h.x, -h.y)), p)); _take(Vector2(p.x, p.z), 5.0); at += 150.0
	var st := {v = PackedVector3Array(), n = PackedVector3Array(), uv = PackedVector2Array(), ix = PackedInt32Array()}
	for i in x.size():
		if i % 4 == 3 or i == x.size() - 1: city.many(s.mesh(), x.slice(i - i % 4, i + 1), city.mat("town", "houses", {stays = false}), 1300.0, 0.0, false, self)
		if i > 0:
			for y in [14.5, 18.5, 22.5]:
				for k in [-4.3, 4.3]:
					var a: Vector3 = x[i - 1] * Vector3(k, y, 0); var b: Vector3 = x[i] * Vector3(k, y, 0)
					for j in 9:
						var t := j / 8.0; var p := a.lerp(b, t) - Vector3.UP * 4.2 * (1.0 - pow(t * 2.0 - 1.0, 2.0)); var o: int = st.v.size(); st.v.append_array([p, p]); st.n.append_array([(b - a).normalized(), (b - a).normalized()]); st.uv.append_array([Vector2(-1, 0), Vector2(1, 0)])
						if j < 8: st.ix.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
	if st.v.is_empty(): return
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = st.v; arr[Mesh.ARRAY_NORMAL] = st.n; arr[Mesh.ARRAY_TEX_UV] = st.uv; arr[Mesh.ARRAY_INDEX] = st.ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); city.one(m, city.mat("cable"), 0.0, 0.0, false, self); await city._breathe()

# ---------------------------------------------------------------- houses
func _take(p: Vector2, rad: float) -> void: var c := Vector2i((p / 40.0).floor()); _taken.get_or_add(c, []).append(Vector3(p.x, p.y, rad))
func _open(p: Vector2, rad: float) -> bool:
	var c := Vector2i((p / 40.0).floor())
	for k in 9: for o: Vector3 in _taken.get(c + Vector2i(k % 3 - 1, k / 3 - 1), []): if Vector2(o.x, o.y).distance_to(p) < o.z + rad: return false
	return true
const WALLS := [Color(0.62, 0.54, 0.40), Color(0.66, 0.64, 0.59), Color(0.56, 0.42, 0.30), Color(0.55, 0.50, 0.46), Color(0.60, 0.48, 0.42), Color(0.50, 0.54, 0.55)]
const TILES := Color(0.23, 0.085, 0.05); const FLAT := Color(0.33, 0.31, 0.29)
## Every kind of building in a few colours. Local +z looks at the park. Name: [mesh, radius it needs].
func _kinds() -> Dictionary:
	var k := {}; var no := 0
	for c in 4:
		var w: Color = WALLS[(c * 2 + 1) % 6]; var roof := P.wall(FLAT); var s := P.new()
		no += 1; s.shift = 320.0 * no; s.box(Vector3(0, -2, 0), Vector3(24, 18.5, 11), P.wall(w, P.GRID, 2.6, 3.1), roof)      # five floors of flats with balconies
		for x in [-8.0, 0.0, 8.0]:
			for f in 5: s.box(Vector3(x, 0.1 + f * 3.1, 6.1), Vector3(4.6, 1.05, 1.3), P.wall(w * (1.12 if c % 2 else 0.8)))
			s.box(Vector3(x, 0, 5.55), Vector3(4.4, 15.6, 0.1), P.wall(w * 0.55, P.BALCONY, 2.2, 3.1))
		s.box(Vector3(4, 16.5, -2), Vector3(4, 2.8, 4), P.wall(w * 0.85), roof); _tanks(s, 16.5, [Vector2(-9, 0), Vector2(-6.5, 1), Vector2(9.5, 2)]); k["flats%d" % c] = [s.loose(), 14.0]
		s = P.new(); no += 1; s.shift = 320.0 * no; w = WALLS[c]; s.box(Vector3(0, -2, 0), Vector3(17, 28.5, 15), P.wall(w, P.GRID, 2.8, 3.1, 1), roof)      # a higher block with coloured corners
		for x in [-8.7, 8.7]: s.box(Vector3(x, -2, 5), Vector3(2.0, 29.6, 5.6), P.wall([Color(0.45, 0.20, 0.12), Color(0.20, 0.30, 0.42), Color(0.55, 0.40, 0.14), w * 0.7][c]))
		for f in 8: s.box(Vector3(0, 0.1 + f * 3.1, 8.0), Vector3(9.4, 1.0, 1.2), P.wall(w * 1.1))
		s.box(Vector3(0, 0, 7.56), Vector3(9, 24.6, 0.1), P.wall(w * 0.5, P.BALCONY, 2.25, 3.1)); s.box(Vector3(-2, 26.5, -3), Vector3(5, 3, 5), P.wall(w * 0.8), roof); _tanks(s, 26.5, [Vector2(4, 2), Vector2(4, -1), Vector2(6, 0)]); k["block%d" % c] = [s.loose(), 13.0]
		s = P.new(); no += 1; s.shift = 320.0 * no; w = WALLS[(c + 1) % 6]; s.box(Vector3(0, -2, 0), Vector3(11, 5.2, 9), P.wall(w, P.GRID, 2.7, 3.2), null); var e := P.box2(12.6, 10.6); var tile := P.wall(TILES * [1.0, 1.25, 0.8, 0.95][c], P.SHEET, 3.2, 3.3, 1); s.prism(e, 3.1, P.box2(3.4, 0.1), 5.9, tile, tile)      # bungalow under tiles
		s.box(Vector3(6.6, -1, 2.0), Vector3(5, 3.7, 5.5), P.wall(w * 0.95), P.wall(TILES)); s.box(Vector3(0, -1, 9.5), Vector3(24, 2.9, 0.25), P.wall(Color(0.50, 0.46, 0.40), P.STONE)); k["bungalow%d" % c] = [s.loose(), 13.0]
		s = P.new(); no += 1; s.shift = 320.0 * no; w = WALLS[(c + 3) % 6]
		for x in [-9.5, 0.0, 9.5]: s.box(Vector3(x, -2, 0), Vector3(8.6, 8.2, 9.5), P.wall(w, P.GRID, 2.9, 3.1), null); s.prism(P.box2(9.8, 10.8, Vector2(x, 0)), 6.1, P.box2(1.2, 0.1, Vector2(x, 0)), 9.2, tile, tile)
		k["row%d" % c] = [s.loose(), 17.0]                                                      # town houses in a row
		s = P.new(); var sheet := P.wall([Color(0.17, 0.27, 0.36), Color(0.40, 0.41, 0.41), Color(0.13, 0.23, 0.17), Color(0.34, 0.28, 0.22)][c], P.SHEET); var pale := P.wall(Color(0.46, 0.45, 0.42) * [1.0, 0.8, 1.0, 1.1][c], P.SHEET)      # a long shed with a ridge roof
		s.box(Vector3(0, -2, 0), Vector3(46, 9.6, 23), pale, null); s.prism(P.box2(46.8, 24.2), 7.5, P.box2(46.8, 0.1), 10.9, sheet, sheet); for x in [-15.0, -3.0, 9.0]: s.box(Vector3(x, 0, 11.55), Vector3(4.4, 4.8, 0.12), P.wall(Color(0.28, 0.30, 0.33), P.SHEET))
		s.box(Vector3(18, 0, 14), Vector3(9, 4.2, 6), P.wall(WALLS[c], P.RIBBON, 2.4, 3.6, 1), roof); k["shed%d" % c] = [s.loose(), 24.0]
	var s := P.new(); no += 1; s.shift = 320.0 * no; var raw := P.wall(Color(0.36, 0.35, 0.33), P.CONCRETE)      # still being built: floors on pillars, stone walls in the lower ones
	for f in 7:
		s.box(Vector3(0, f * 3.2 - 0.3, 0), Vector3(20, 0.32, 13), raw); if f == 6: break
		for x in 5:
			for z in 3: s.box(Vector3(-9.3 + x * 4.65, f * 3.2 - (2.0 if f == 0 else 0.0), -5.8 + z * 5.8), Vector3(0.4, 3.2 + (2.0 if f == 0 else 0.0), 0.4), raw)
		if f < 3: s.box(Vector3(0, f * 3.2, 0), Vector3(18.8, 2.9, 11.6), P.wall(Color(0.42, 0.39, 0.34), P.GRID, 2.4, 3.2))
	for x in 5: s.box(Vector3(-9.3 + x * 4.65, 19.2, 5.8), Vector3(0.12, 1.3, 0.12), P.wall(BROWN_IRON))
	k["bones"] = [s.loose(), 13.0]
	s = P.new(); no += 1; s.shift = 320.0 * no; s.box(Vector3(0, -2, 0), Vector3(40, 15.4, 14), P.wall(Color(0.58, 0.57, 0.54), P.RIBBON, 3.0, 3.6, 1), P.wall(FLAT)); s.box(Vector3(-14, -2, 6), Vector3(9, 18.6, 8), P.wall(Color(0.30, 0.36, 0.42), P.CURTAIN, 2.2, 3.6, 1), P.wall(FLAT)); _tanks(s, 13.4, [Vector2(6, 0), Vector2(9, 0)]); k["office"] = [s.loose(), 21.0]
	s = P.new(); for q in [Vector3(-9, 17, 0), Vector3(0, 17, 1), Vector3(9, 13, 0)]: s.prism(P.round2(4.0, 14, Vector2(q.x, q.z)), -1, P.round2(4.0, 14, Vector2(q.x, q.z)), q.y, P.wall(Color(0.60, 0.59, 0.55), P.SHEET), null, true); s.prism(P.round2(4.1, 14, Vector2(q.x, q.z)), q.y, P.round2(0.6, 14, Vector2(q.x, q.z)), q.y + 2.0, P.wall(Color(0.50, 0.50, 0.48)), null, true)
	s.beam(Vector3(-13, 0, 0), Vector3(-9, 20, 0), 0.7, P.wall(Color(0.5, 0.42, 0.2))); s.beam(Vector3(-10, 19.6, 0), Vector3(11, 19.6, 0), 0.8, P.wall(Color(0.45, 0.45, 0.45))); k["silos"] = [s.loose(), 16.0]
	s = P.new(); var iron := P.wall(Color(0.36, 0.37, 0.38))                                          # water tank on a steel frame
	for a in 4:
		var p := Vector2.from_angle(PI / 4 + a * PI / 2); var q := Vector2.from_angle(PI / 4 + (a + 1) * PI / 2); s.beam(Vector3(p.x * 4.2, -1, p.y * 4.2), Vector3(p.x * 3.4, 16, p.y * 3.4), 0.34, iron)
		for y in [0.0, 5.3, 10.6]: s.beam(Vector3(p.x * 4.0, y, p.y * 4.0), Vector3(q.x * 3.6, y + 5.3, q.y * 3.6), 0.12, iron); s.beam(Vector3(q.x * 4.0, y, q.y * 4.0), Vector3(p.x * 3.6, y + 5.3, p.y * 3.6), 0.12, iron); s.beam(Vector3(p.x * 3.6, y + 5.3, p.y * 3.6), Vector3(q.x * 3.6, y + 5.3, q.y * 3.6), 0.16, iron)
	s.box(Vector3(0, 16, 0), Vector3(6.4, 3.8, 6.4), P.wall(Color(0.56, 0.57, 0.55), P.STONE), P.wall(Color(0.4, 0.4, 0.4))); k["tank"] = [s.loose(), 7.0]
	return k
const BROWN_IRON := Color(0.30, 0.16, 0.09)
func _tanks(s: Shapes, y: float, at: Array) -> void: for p: Vector2 in at: s.prism(P.round2(0.95, 8, p), y, P.round2(0.95, 8, p), y + 2.1, P.wall(Color(0.035, 0.035, 0.04)), null, true); s.prism(P.round2(0.95, 8, p), y + 2.1, P.round2(0.3, 8, p), y + 2.5, P.wall(Color(0.05, 0.05, 0.055)), null, true)
## 0 green suburbs in the west .. 1 the industrial side in the east.
func _side_of_town(p: Vector2) -> float: return smoothstep(-1250.0, 900.0, p.x + p.y * 0.25)
func _houses() -> void:
	var kinds := _kinds(); await city._breathe(); var lots := {}; var l := (way.size() - 1) * EVERY; var rows := 9; var n := 0
	for g in city.barrier.gate_at: for k in 8: _take(g + city.barrier.outward(g) * k * 10.0, 9.0)
	for row in rows:
		var at := 90.0 + r.randf() * 20.0; var gone := 40.0 + row * 37.0
		while at < l - 90.0:
			var i := int(at / EVERY); var p3 := on_road(at, gone + r.randf_range(-4, 4)); var p := Vector2(p3.x, p3.z); var far := maxf(absf(p.x), absf(p.y)) - city.half; var t := _side_of_town(p); var o := out[i]; var c := r.randi() % 4; var pick := ""; var x := r.randf()
			if t < 0.18: pick = "bungalow%d" % c if x < 0.42 else "row%d" % c if x < 0.50 else ""
			elif t < 0.40: pick = "bungalow%d" % c if x < 0.18 else "row%d" % c if x < 0.40 else "flats%d" % c if x < 0.68 else "block%d" % c if x < 0.75 else "office" if x < 0.78 else "tank" if x < 0.80 else ""
			elif t < 0.72: pick = "flats%d" % c if x < 0.40 else "block%d" % c if x < 0.62 else "row%d" % c if x < 0.70 else "shed%d" % c if x < 0.80 else "bones" if x < 0.86 else "office" if x < 0.90 else "tank" if x < 0.92 else ""
			else: pick = "shed%d" % c if x < 0.52 else "office" if x < 0.60 else "silos" if x < 0.65 else "flats%d" % c if x < 0.75 else "block%d" % c if x < 0.80 else "bones" if x < 0.83 else "tank" if x < 0.86 else ""
			if pick == "": at += r.randf_range(20, 34); continue
			var rad: float = kinds[pick][1]; at += rad * 2.0 + r.randf_range(2.0, 9.0)
			if far > 150.0 or city.bridge.away(p) < rad + 9.0 or not _open(p, rad * 0.86): continue
			var turn := atan2(-o.x, -o.y) + (PI / 2.0 if r.randf() < 0.18 and rad < 15.0 else 0.0) + r.randf_range(-0.05, 0.05); var key := Vector2i((p / CELL).floor()); if not lots.has(key): lots[key] = P.heap()
			_take(p, rad * 0.86); n += 1; P.drop(lots[key], kinds[pick][0], Transform3D(Basis(Vector3.UP, turn), Vector3(p.x - key.x * CELL, city.land(p.x, p.y), p.y - key.y * CELL))); homes += 1
			if n % 20 == 0: await city._breathe()
	for key: Vector2i in lots: var m := city.one(P.pile(lots[key]), city.mat("town", "houses", {stays = false}), 1700.0, 0.0, false, self); m.position = Vector3(key.x * CELL, 0, key.y * CELL); await city._breathe()
var homes := 0

# ---------------------------------------------------------------- trees
## Tall pale gum trees, round shade trees (some of them jacarandas, violet before the rains) and flat acacias. far 0: leaves, 1: a few big cards.
func _tree(kind: int, far: int, sd: int) -> Shapes:
	var q := RandomNumberGenerator.new(); q.seed = sd; var s := P.new(); var bark := [Color(0.42, 0.37, 0.30, 0), Color(0.16, 0.12, 0.09, 0), Color(0.20, 0.15, 0.11, 0)][kind] as Color; var high: float = [19.0, 10.0, 7.5][kind]; var seg := 6 if far == 0 else 3
	s.prism(P.round2([0.34, 0.30, 0.24][kind], seg), -0.5, P.round2([0.10, 0.14, 0.12][kind], seg, Vector2(0.3, 0.2)), high * [0.86, 0.5, 0.62][kind], [bark, Vector2.ONE], null, true); var balls: Array[Vector4] = []
	match kind:
		0: for i in 12: var y := lerpf(0.32, 0.98, i / 11.0); var a := q.randf() * TAU; var o := (1.0 - absf(y - 0.62)) * 1.9 * q.randf_range(0.5, 1.2); balls.append(Vector4(cos(a) * o, high * y, sin(a) * o, lerpf(2.7, 1.5, absf(y - 0.6) * 2.0)))
		1: for i in 9: var a := TAU * i / 8.0 + q.randf(); var o := 0.0 if i == 8 else 2.9 * q.randf_range(0.7, 1.1); balls.append(Vector4(cos(a) * o, high * (0.92 if i == 8 else q.randf_range(0.55, 0.8)), sin(a) * o, 2.5))
		2: for i in 9: var a := TAU * i / 8.0 + q.randf(); var o := 0.0 if i == 8 else 3.2 * q.randf_range(0.7, 1.2); balls.append(Vector4(cos(a) * o, high * q.randf_range(0.84, 0.98), sin(a) * o, 2.1))
	for b in balls:
		if far == 0: var e := Vector3(b.x, b.y - b.w * 0.3, b.z); s.beam(Vector3(e.x * 0.15, e.y * 0.72, e.z * 0.15), e, 0.10, [bark, Vector2.ONE])
		for i in ([30, 26, 40] if far == 0 else [3, 4, 4])[kind]:
			var d := Vector3(q.randfn(), q.randfn() * (0.8 if kind < 2 else 0.22), q.randfn()).normalized() * pow(q.randf(), 0.4); if kind == 2: d.y *= 0.55
			var c := Vector3(b.x, b.y, b.z) + d * b.w * (0.95 if far == 0 else 0.55); var z := b.w * (q.randf_range(0.28, 0.42) if far == 0 else q.randf_range(0.80, 1.05)); var turn := Basis.from_euler(Vector3(q.randf_range(-1.2, 1.2) if kind < 2 else q.randf_range(-0.4, 0.4), q.randf() * TAU, q.randf_range(-0.6, 0.6))); var nn := (Vector3(c.x, (c.y - high * 0.55) * 0.8, c.z) * 0.35 + Vector3.UP * 0.5 + d * 0.4).normalized()
			var lit := clampf((c.y - high * 0.4) / (high * 0.6), 0.0, 1.0) * 0.6 + 0.4 * d.length(); var card := [Color(q.randf(), lit, kind / 4.0, 1.0), Vector2(z, 0)]
			if kind == 2: s.quad(c + turn * Vector3(-z, 0, -z), c + turn * Vector3(z, 0, -z), c + turn * Vector3(z, 0, z), c + turn * Vector3(-z, 0, z), [nn, nn, nn, nn], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], card)
			else: s.quad(c + turn * Vector3(-z, -z, 0), c + turn * Vector3(z, -z, 0), c + turn * Vector3(z, z, 0), c + turn * Vector3(-z, z, 0), [nn, nn, nn, nn], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], card)
	return s
var grown := 0
func _trees() -> void:
	var near := []; var far := []; for k in 3: near.append(_tree(k, 0, 5 + k).mesh()); far.append(_tree(k, 1, 5 + k).loose()); await city._breathe()
	var cells := {}; var l := (way.size() - 1) * EVERY; var put := func(p: Vector2, kind: int, s: float) -> void:
		if city.bridge.away(p) < 14.0 or not _open(p, 1.6) or maxf(absf(p.x), absf(p.y)) > city.half + 420.0: return
		var c := Vector2i((p / CELL).floor()); if not cells.has(c): cells[c] = [[], [], []]
		_take(p, 1.4); cells[c][kind].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.88, 1.12), s)), Vector3(p.x, city.land(p.x, p.y) - 0.1, p.y))); grown += 1
	var at := 60.0
	while at < l - 60.0:                                        # along the road: loose rows of gum and shade trees, thicker in the west
		var p3 := on_road(at, 0.0); var t := _side_of_town(Vector2(p3.x, p3.z)); var west := smoothstep(0.42, 0.12, t); var o := out[int(at / EVERY)]; var p := Vector2(p3.x, p3.z)
		if r.randf() < 0.35 + west * 0.5: put.call(p + o * r.randf_range(19, 27), 0 if r.randf() < 0.6 else 1, r.randf_range(0.6, 1.05))
		if r.randf() < 0.22 + west * 0.6: put.call(p - o * r.randf_range(18, 40), 2 if r.randf() < 0.5 else 1, r.randf_range(0.45, 0.95))
		for k in 3 + int(west * 20.0): if r.randf() < 0.55: put.call(p + o * r.randf_range(28.0, 300.0 + 120.0 * west), 0 if r.randf() < 0.30 else 1, r.randf_range(0.55, 1.15))
		at += 11.0
		if int(at) % 5 == 0: await city._breathe()
	for i in 520:                                              # the open side: acacias beyond the end of the land, so that the plain does not end
		var p := Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)) * (city.half + 400.0); if maxf(absf(p.x), absf(p.y)) > city.half + 6.0 and city.barrier.side(p).x < 0.0: put.call(p, 2, r.randf_range(0.6, 1.1))
	await city._breathe(); var mt := city.mat("tree")
	for c: Vector2i in cells:
		var st := P.heap(); var o := Vector3((c.x + 0.5) * CELL, 0, (c.y + 0.5) * CELL)
		for k in 3:
			for x: Transform3D in cells[c][k]: P.drop(st, far[k], Transform3D(x.basis, x.origin - o))
			if cells[c][k].is_empty(): continue
			var xs := []; for x: Transform3D in cells[c][k]: xs.append(Transform3D(x.basis, x.origin - o))
			var m := city.many(near[k], xs, mt, 175.0, 0.0, false, self); m.position = o
		var n := city.one(P.pile(st), mt, 1900.0, 175.0, false, self); n.position = o; await city._breathe()

# ---------------------------------------------------------------- traffic
var cars: Array[MultiMesh] = []; var trips := []; var beams: MultiMesh; var _shown := []
func _traffic() -> void:
	var tyre := P.wall(Color(0.02, 0.02, 0.02)); var pane := P.wall(Color(0.03, 0.03, 0.035), P.CABIN, 1.1, 3.0); var list := []; var white := P.wall(Color.WHITE)
	# car, minibus, lorry, bus: they drive towards -z
	var s := P.new(); s.box(Vector3(0, 0.32, 0), Vector3(1.75, 0.62, 4.3), white); s.prism(P.box2(1.6, 2.5, Vector2(0, 0.25)), 0.94, P.box2(1.3, 1.5, Vector2(0, 0.35)), 1.48, pane, white); _wheels(s, 0.78, 1.35, 0.32, tyre); _eyes(s, 0.7, 2.16, 0.68); list.append(s.mesh())
	s = P.new(); s.box(Vector3(0, 0.38, 0), Vector3(1.8, 0.95, 4.8), white); s.prism(P.box2(1.78, 4.5, Vector2(0, 0.1)), 1.33, P.box2(1.6, 4.0, Vector2(0, 0.25)), 1.95, pane, white); s.box(Vector3(0, 0.95, 0), Vector3(1.83, 0.16, 4.82), P.wall(Color(0.75, 0.55, 0.05))); s.box(Vector3(0, 1.95, 0.25), Vector3(1.6, 0.14, 4.0), white); _wheels(s, 0.82, 1.5, 0.35, tyre); _eyes(s, 0.72, 2.41, 0.8); list.append(s.mesh())
	s = P.new(); s.box(Vector3(0, 0.7, -3.7), Vector3(2.4, 1.0, 2.0), white); s.prism(P.box2(2.4, 2.0, Vector2(0, -3.7)), 1.7, P.box2(2.3, 1.6, Vector2(0, -3.6)), 2.7, pane, white); s.box(Vector3(0, 1.0, 1.1), Vector3(2.5, 2.6, 7.2), P.wall(Color(0.55, 0.55, 0.53), P.SHEET)); s.box(Vector3(0, 0.6, 1.1), Vector3(2.2, 0.4, 7.2), tyre); _wheels(s, 1.05, 3.3, 0.5, tyre); _eyes(s, 0.95, 4.71, 1.0); list.append(s.mesh())
	s = P.new(); s.box(Vector3(0, 0.45, 0), Vector3(2.5, 1.1, 10.5), white); s.box(Vector3(0, 1.55, 0), Vector3(2.48, 1.0, 10.4), pane); s.box(Vector3(0, 2.55, 0), Vector3(2.5, 0.45, 10.5), white); _wheels(s, 1.05, 3.4, 0.5, tyre); _eyes(s, 1.0, 5.26, 0.9); list.append(s.mesh())
	var paint := [Color(0.55, 0.55, 0.54), Color(0.06, 0.06, 0.07), Color(0.28, 0.29, 0.31), Color(0.38, 0.05, 0.04), Color(0.05, 0.10, 0.25), Color(0.62, 0.62, 0.60)]; var l := (way.size() - 1) * EVERY; var none: Array = [[], [], [], []]; var cols: Array = [[], [], [], []]
	for i in 40:
		var k: int = [0, 0, 1, 0, 2, 1, 0, 3][i % 8]; var slow := k >= 2; trips.append([k, none[k].size(), r.randf() * l, (r.randf_range(13, 17) if slow else r.randf_range(18, 26)), 1.0 if i % 2 else -1.0, 4.4 if not slow and r.randf() < 0.5 else 8.3]); none[k].append(Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
		cols[k].append(Color(0.60, 0.60, 0.58) if k == 1 else paint[r.randi() % 6])
	for k in 4: var m := city.many(list[k], none[k], city.mat("town", "houses", {stays = false}), 0.0, 0.0, false, self, cols[k]); m.custom_aabb = City.EVERYWHERE; cars.append(m.multimesh); _shown.append(m)
	var x := []; var c := []; var e := []; for i in trips.size() * 2: x.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0))); c.append(Color(1.0, 0.93, 0.78) * 1.6 if i % 2 == 0 else Color(0.9, 0.04, 0.02) * 0.9); e.append(Color(1.3 if i % 2 == 0 else 0.7, 0, 1, 0))
	var b := city.many(_spark(), x, city.mat("lights", "lights_many", {many = true}), 0.0, 0.0, false, self, c, e); b.custom_aabb = City.EVERYWHERE; beams = b.multimesh; city.night_only.append(b); _drive(0.0)
func _wheels(s: Shapes, x: float, z: float, rad: float, w: Array) -> void: for a in [-x, x]: for b in [-z, z]: s.box(Vector3(a, 0.02, b), Vector3(0.26, rad * 2.0, rad * 1.8), w)
func _eyes(s: Shapes, x: float, z: float, y: float) -> void: for a in [-x, x]: s.box(Vector3(a, y, -z), Vector3(0.34, 0.16, 0.05), P.wall(Color(1.0, 0.95, 0.82), P.LAMP)); s.box(Vector3(a, y, z), Vector3(0.30, 0.14, 0.05), P.wall(Color(0.8, 0.03, 0.02), P.LAMP))
## Kenya drives on the left.
func _drive(dt: float) -> void:
	var l := (way.size() - 1) * EVERY; var i := 0; var night := city.lamps > 0.01
	for t in trips:
		t[2] = fposmod(t[2] + t[3] * dt * t[4], l); var s: float = t[2]; var left: float = t[4] * t[5] * _side; var p := on_road(s, left, 0.0); var h := _heading(s) * float(t[4]); var x := Transform3D(Basis(Vector3.UP, atan2(-h.x, -h.y)), p); cars[t[0]].set_instance_transform(t[1], x)
		if night: var long: float = [2.3, 2.5, 4.8, 5.3][t[0]]; beams.set_instance_transform(i, Transform3D(x.basis, x * Vector3(0, 0.8, -long))); beams.set_instance_transform(i + 1, Transform3D(x.basis.rotated(Vector3.UP, PI), x * Vector3(0, 0.8, long)))
		i += 2
var _look := 0.0; var busy := false
func _process(dt: float) -> void:
	if trips.is_empty(): return
	_look -= dt
	if _look <= 0.0:
		_look = 0.5; var cam := get_viewport().get_camera_3d(); var p := Vector2(cam.global_position.x, cam.global_position.z) if cam else Vector2.ZERO; var d := city.barrier.side(p).x; busy = d > -(1100.0 if city.lamps > 0.01 else 750.0)
		for m in _shown: m.visible = busy
	if busy: _drive(dt)
