extends SceneTree
## Makes the parts of a homestead once -> village/parts.scn (houses, fence, household things, each with its light versions).
## Run: godot --headless --audio-driver Dummy --path . --script res://village/build_parts.gd
var r := RandomNumberGenerator.new(); var top := Node3D.new(); var nz := FastNoiseLite.new()
func _init() -> void:
	nz.frequency = 0.55; nz.fractal_octaves = 3; top.name = "Parts"
	for i in 4: _keep("house%d" % i, _house(i), true)
	for i in 3: _keep("thorn%d" % i, _thorns(i, 0), false); _keep("mid%d" % i, _thorns(i, 1), false)
	_keep("far", _thorns(0, 2), false); _keep("weak", _thorns(7, 3), false); _keep("weakfar", _thorns(7, 4), false)
	for i in 3: _keep("yard%d" % i, _things(i), true)
	_keep("hearth", _hearth(), true)
	var ps := PackedScene.new(); ps.pack(top); print("parts ", error_string(ResourceSaver.save(ps, "res://village/parts.scn", ResourceSaver.FLAG_COMPRESS))); quit()
func _keep(nm: String, st: SurfaceTool, lods: bool) -> void:
	st.index(); var m: ArrayMesh
	if lods: var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); im.generate_lods(60.0, 25.0, []); m = im.get_mesh()
	else: m = st.commit()
	var n := MeshInstance3D.new(); n.name = nm; n.mesh = m; top.add_child(n); n.owner = top; print(nm, " ", m.surface_get_array_index_len(0) / 3, " triangles")
func _st() -> SurfaceTool: var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); return s
## A bent stick with few sides.
func _stick(st: SurfaceTool, pts: Array, ra: float, rb: float, col: Color, seg := 5, u := 0.0) -> void:
	var rows := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var s := d.cross(Vector3(0.31, 0.12, 0.94)).normalized(); var w := s.cross(d); var row := []; var q := lerpf(ra, rb, float(i) / (pts.size() - 1))
		for j in seg + 1: var a := TAU * j / seg; var e := s * cos(a) + w * sin(a); row.append([pts[i] + e * q, e, Vector2(u if u >= 1.0 else float(j) / seg * 0.45, i * 0.4)])
		rows.append(row)
	_net(st, rows, col)
## Joins rows of [place, normal, uv].
func _net(st: SurfaceTool, rows: Array, col: Color, col2 := Color(-1, 0, 0)) -> void:
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			for k in [[i, j], [i + 1, j + 1], [i, j + 1], [i, j], [i + 1, j], [i + 1, j + 1]]:
				var q: Array = rows[k[0]][k[1]]; st.set_color(q[3] if q.size() > 3 else col); st.set_normal(q[1]); st.set_uv(q[2]); st.add_vertex(q[0])
# ------------------------------------------------ houses
## Flat height of the plastered loaf at s (0 middle .. 1 wall): a wall that leans in a little, a round shoulder, an almost flat roof.
func _house(sd: int) -> SurfaceTool:
	r.seed = 40 + sd; nz.seed = sd; var st := _st(); var a := r.randf_range(2.35, 2.75); var b := r.randf_range(1.38, 1.60); var H := r.randf_range(1.58, 1.80); var seg := 60; var rows := []
	var ring := func(x: float, y: float, lift := 0.0) -> Array:            # x along the skin: 0 foot, 1 top of the wall, 2 middle of the roof
		var row := []
		for j in seg + 1:
			var t := TAU * (j % seg) / seg; var c := cos(t); var s := sin(t); var e := 2.0 / 3.1; var dir := Vector2(signf(c) * pow(absf(c), e) * a, signf(s) * pow(absf(s), e) * b)
			var p := Vector3(dir.x * x, y, dir.y * x); var n := nz.get_noise_3d(p.x * 1.1, p.y * 1.4, p.z * 1.1) * 0.13 + nz.get_noise_3d(p.x * 4.0, p.y * 4.0 + 9.0, p.z * 4.0) * 0.045
			var out := Vector3(dir.x / a, 0, dir.y / b).normalized(); p += out * n * minf(x * 1.3, 1.0) + Vector3.UP * n * (0.9 if y > H * 0.75 else 0.0); p.y += lift + (0.05 * sin(p.x * 1.3 + sd) if y > H * 0.7 else 0.0); row.append([p, Vector3.UP, Vector2(float(j) / seg * (a + b) * 3.1, y)])
		return row
	for q: Array in [[1.07, -0.55], [1.055, 0.0], [1.02, 0.16], [1.0, 0.40], [0.99, 0.66], [0.98, H * 0.58], [0.965, H * 0.70], [0.935, H * 0.81], [0.87, H * 0.90], [0.76, H * 0.955], [0.60, H * 0.985], [0.40, H], [0.20, H * 1.005], [0.03, H * 1.01]]: rows.append(ring.call(q[0], q[1]))
	for row: Array in rows: for q: Array in row: q.append(Color(0, 0, smoothstep(0.55, 0.0, q[0].y)))
	_smooth(rows, true); _net(st, rows, Color())
	# the entrance: a low tunnel that turns once, so that neither wind nor eyes come straight in
	var side := 1.0 if sd % 2 == 0 else -1.0; var P := []; var from := Vector3(-side * a * 0.52, 0, b * 0.80); var h := H * 0.76; var w := 0.40
	for i in 9: var t := i / 8.0; P.append(from + Vector3(-side * 0.80 * pow(t, 1.9), 0, 1.22 * sin(t * 1.35)))
	var outer := []; var inner := []; var m := 13
	for i in 9:
		var d: Vector3 = (P[mini(i + 1, 8)] - P[maxi(i - 1, 0)]).normalized(); var s := Vector3(d.z, 0, -d.x); var ro := []; var ri := []; var t := i / 8.0
		for j in m:
			var g := PI * j / (m - 1.0); var x := -cos(g); var y := pow(sin(g), 0.55); x = signf(x) * pow(absf(x), 0.75); var n := nz.get_noise_3d(P[i].x * 2.0 + x, y * 2.0 + 30.0, P[i].z * 2.0) * 0.09; var fat := (0.17 + n) * (1.0 - 0.72 * pow(smoothstep(0.70, 1.0, t), 1.6))
			var base := -0.5 if j == 0 or j == m - 1 else 0.0
			ro.append([P[i] + s * x * (w + fat) + Vector3.UP * (y * (h - 0.03 * t) + (fat if y > 0.6 else 0.0) + base), Vector3.UP, Vector2(j * 0.24, i * 0.17), Color(0, 0, smoothstep(0.5, 0.0, y * h))])
			ri.append([P[i] + s * x * w + Vector3.UP * (y * (h - 0.03 * t) + base), Vector3.UP, Vector2(j * 0.2, i * 0.17), Color(clampf(1.12 - t * 0.95, 0.0, 1.0), 0, 0)])
		outer.append(ro); inner.append(ri)
	_smooth(outer, false); _smooth(inner, false); _net(st, outer, Color()); inner.reverse(); _net(st, inner, Color())
	var lip := []; for q: Array in [outer[8], inner[0]]: var row := []; for v: Array in q: row.append([v[0], (P[8] - P[7]).normalized(), Vector2(v[0].x + v[0].z, v[0].y), Color(0.12, 0, 0)]); lip.append(row)
	_net(st, lip, Color())
	var dark := []; var mid: Vector3 = P[2]                       # what one sees looking in
	for j in m: dark.append(inner[6][j])
	for j in m - 1:
		for v: Vector3 in [mid + Vector3.UP * 0.3, dark[j][0], dark[j + 1][0]]: st.set_color(Color(1, 0, 0)); st.set_normal((P[8] - P[2]).normalized()); st.set_uv(Vector2.ZERO); st.add_vertex(v)
	# ends of the frame show, and a hole for the smoke
	for i in 22:
		var t := r.randf() * TAU; var e := 2.0 / 3.1; var o := Vector3(signf(cos(t)) * pow(absf(cos(t)), e) * a, 0, signf(sin(t)) * pow(absf(sin(t)), e) * b); var y := r.randf_range(0.5, H * 0.84); var d := (Vector3(o.x / a, r.randf_range(-0.1, 0.35), o.z / b) + Vector3(r.randf_range(-0.7, 0.7), 0, r.randf_range(-0.7, 0.7))).normalized()
		if o.z > b * 0.5 and absf(o.x - from.x) < 0.9: continue
		var p := o * 0.95 + Vector3.UP * y; _stick(st, [p, p + d * r.randf_range(0.10, 0.26)], 0.019, 0.013, Color(0, 1, 0), 4)
	for s: float in [-1.0, 1.0]: var d := (P[8] - P[7] as Vector3).normalized(); var q: Vector3 = P[8] + Vector3(d.z, 0, -d.x) * s * (w + 0.03) + d * 0.03; _stick(st, [q - Vector3.UP * 0.3, q + Vector3.UP * h * 0.5, q + Vector3(0.02, h + r.randf_range(0.05, 0.22), 0)], 0.035, 0.026, Color(0, 1, 0), 5)
	var hole := Vector3(side * a * 0.3, H * 1.005 + 0.035 + 0.05 * sin(side * a * 0.39 + sd), 0.1); hole.y += nz.get_noise_3d(hole.x * 1.1, H * 1.4, 0.11) * 0.12
	for j in 9: for v: Vector3 in [hole, hole + Vector3(cos(TAU * j / 9.0), 0, sin(TAU * j / 9.0)) * 0.10, hole + Vector3(cos(TAU * (j + 1) / 9.0), 0, sin(TAU * (j + 1) / 9.0)) * 0.10]: st.set_color(Color(1, 0, 0)); st.set_normal(Vector3.UP); st.set_uv(Vector2.ZERO); st.add_vertex(v)
	return st
## Normals from the neighbours in the net. closed: the last column is the first.
func _smooth(rows: Array, closed: bool) -> void:
	var nn := []
	for i in rows.size():
		var o := []; var n: int = rows[i].size()
		for j in n:
			var l := (j - 1 if j > 0 else n - 2) if closed else maxi(j - 1, 0); var g := (j + 1 if j < n - 1 else 1) if closed else mini(j + 1, n - 1)
			var du: Vector3 = rows[i][g][0] - rows[i][l][0]; var dv: Vector3 = rows[mini(i + 1, rows.size() - 1)][j][0] - rows[maxi(i - 1, 0)][j][0]; o.append(dv.cross(du).normalized())
		nn.append(o)
	var up := 0.0; for o: Array in nn: for v: Vector3 in o: up += v.y
	for i in rows.size(): for j in rows[i].size(): rows[i][j][1] = nn[i][j] * (1.0 if up > 0.0 else -1.0)
# ------------------------------------------------ thorns
## Two metres of fence along x. how 0: near, 1: from fifty metres, 2: far away, 3: a thin place, 4: the thin place far away
func _thorns(sd: int, how: int) -> SurfaceTool:
	r.seed = 90 + sd * 7 + (0 if how < 3 else 3); var st := _st(); var H := 0.75 if how >= 3 else 1.72; var cards: int = [92, 24, 8, 16, 4][how]; var big: float = [1.0, 1.75, 2.3, 0.85, 1.4][how]
	for i in cards:
		var y := pow(r.randf(), 0.85) * H; var q := y / H; var tile := r.randi() % 4 if how == 0 else 2 + r.randi() % 2 if how < 3 else r.randi() % 3; if how == 0 and i % 3 == 0: tile = 3
		var z := r.randf_range(-1, 1) * lerpf(0.62, 0.20, q) * (0.5 if how == 2 else 1.0); var c := Vector3(r.randf_range(-1.0, 1.0) if how != 2 else -0.83 + i * 0.33, minf(y, H - 0.32 * big * 0.6), z); var L := r.randf_range(1.05, 1.55) * big; var W := r.randf_range(0.75, 1.1) * (big if how < 1 or how > 2 else big * 0.72)
		c.y = maxf(c.y, W * 0.24)
		var yaw := r.randf_range(-0.65, 0.65) + (PI if r.randf() < 0.5 else 0.0); var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, r.randf_range(-0.25, 0.55)) * Basis(Vector3.RIGHT, r.randf_range(-0.9, 0.9) if how != 2 else r.randf_range(-0.2, 0.2))
		var deep := (1.0 - absf(z) / lerpf(0.62, 0.20, q)) * 0.55 * (1.0 - q * 0.7) + (1.0 - q) * 0.30; var tone := r.randf(); var uv := Vector2(tile % 2, tile / 2) * 0.5; var out := (Vector3(0, 0.5, signf(z) if absf(z) > 0.06 else 0.0) + b.z * signf(b.z.z * z) * 0.4).normalized()
		for w: Array in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
			st.set_color(Color(clampf(deep, 0.0, 0.95), tone, 0)); st.set_normal(out); st.set_uv(uv + Vector2(w[0] * 0.5 + 0.5, 0.5 - w[1] * 0.5) * 0.5); st.add_vertex(c + b * Vector3(w[0] * L * 0.5, w[1] * W * 0.5, 0))
	if how == 0 or how == 3:
		for i in 11 if how == 0 else 6:
			var y := r.randf_range(0.0, H * 0.7); var z := r.randf_range(-0.6, 0.6) * lerpf(1.0, 0.5, y / H); var yaw := r.randf_range(-0.6, 0.6) + (PI if r.randf() < 0.5 else 0.0); var d := Vector3(cos(yaw), r.randf_range(0.0, 0.55), sin(yaw)).normalized(); var L := r.randf_range(0.8, 1.7); var p := Vector3(r.randf_range(-0.9, 0.9), y, z) - d * L * 0.5; p.y = maxf(p.y, 0.02); var bend := Vector3(r.randf_range(-0.1, 0.1), r.randf_range(-0.05, 0.16), r.randf_range(-0.12, 0.12)); var ra := r.randf_range(0.016, 0.038)
			_stick(st, [p, p + d * L * 0.35 + bend, p + d * L * 0.7 + bend * 0.7, p + d * L], ra, ra * 0.35, Color(0.15 + 0.4 * (1.0 - y / H), r.randf(), 1.0), 4)
	if how == 0:                                               # and the thin ends stick out of it everywhere
		for i in 26: var y := r.randf_range(0.5, H); var s := 1.0 if r.randf() < 0.5 else -1.0; var p := Vector3(r.randf_range(-1, 1), y, s * lerpf(0.5, 0.12, y / H)); var d := Vector3(r.randf_range(-0.8, 0.8), r.randf_range(0.1, 1.0), s * r.randf_range(0.1, 0.8)).normalized() * r.randf_range(0.25, 0.6); _stick(st, [p, p + d * 0.5 + Vector3(0, 0.03, 0), p + d], 0.009, 0.003, Color(0.1, r.randf(), 1.0), 3)
	return st
# ------------------------------------------------ things
func _lathe(st: SurfaceTool, at: Vector3, prof: Array, col: Color, lean := Vector3.ZERO, seg := 10) -> void:
	var rows := []; var b := Basis.from_euler(lean)
	for q: Array in prof: var row := []; for j in seg + 1: var a := TAU * (j % seg) / seg; row.append([at + b * Vector3(cos(a) * q[0], q[1], sin(a) * q[0]), Vector3.UP, Vector2(2, 0)]); rows.append(row)
	_smooth(rows, true); _net(st, rows, col)
func _gourd(st: SurfaceTool, at: Vector3, s: float, lean := Vector3.ZERO) -> void:
	var c := Color(0.50, 0.30, 0.15).lerp(Color(0.28, 0.15, 0.08), r.randf()); _lathe(st, at, [[0.0, 0.0], [0.075 * s, 0.015 * s], [0.115 * s, 0.09 * s], [0.110 * s, 0.17 * s], [0.070 * s, 0.26 * s], [0.045 * s, 0.34 * s], [0.040 * s, 0.42 * s]], c, lean); _lathe(st, at + Basis.from_euler(lean) * Vector3(0, 0.40 * s, 0), [[0.050 * s, 0.0], [0.050 * s, 0.07 * s], [0.0, 0.085 * s]], Color(0.30, 0.17, 0.10), lean)
	_lathe(st, at + Basis.from_euler(lean) * Vector3(0, 0.215 * s, 0), [[0.098 * s, 0.0], [0.092 * s, 0.022 * s]], Color(0.78, 0.76, 0.70) if r.randf() < 0.5 else Color(0.62, 0.10, 0.07), lean)
func _wood(st: SurfaceTool, o: Vector3, yaw: float, n: int) -> void:
	var b := Basis(Vector3.UP, yaw); var i := 0; var row := 0; var wide := 9
	while i < n:
		for j in wide - row:
			if i >= n: break
			i += 1; var p := o + b * Vector3((j - (wide - row) * 0.5) * 0.105 + r.randf_range(-0.02, 0.02), 0.05 + row * 0.088, r.randf_range(-0.12, 0.12)); var L := r.randf_range(0.55, 0.85); var d := b * Vector3(r.randf_range(-0.07, 0.07), r.randf_range(-0.03, 0.03), 1.0); var c := Color(0.40, 0.33, 0.27).lerp(Color(0.54, 0.46, 0.38), r.randf())
			_stick(st, [p - d * L, p + Vector3(r.randf_range(-0.03, 0.03), 0.015, 0), p + d * L], r.randf_range(0.026, 0.046), r.randf_range(0.018, 0.034), c, 5)
		row += 1
func _hide(st: SurfaceTool, o: Vector3, yaw: float, col: Color, pale: Color) -> void:
	var b := Basis(Vector3.UP, yaw); var rows := []; var ph := r.randf() * 9.0      # stretched on the ground, hair side down
	for i in 9:
		var row := []; for j in 25: var a := TAU * (j % 24) / 24.0; var R := (0.66 + 0.10 * cos(4.0 * a) + 0.05 * cos(a * 7.0 + ph)) * (1.0 + 0.30 * absf(cos(a))); var q := i / 8.0; row.append([o + b * Vector3(cos(a) * R * q, 0.055 + 0.03 * sin(q * 5.0 + a * 3.0 + ph) * (1.0 - q) + 0.03 * q * q, sin(a) * R * q), Vector3.UP, Vector2(1, 0), col.lerp(pale, smoothstep(0.45, 1.0, q) * 0.7)])
		rows.append(row)
	_net(st, rows, col)
	for j in 12: var a := TAU * (j + 0.5) / 12.0; var R := (0.68 + 0.10 * cos(4.0 * a) + 0.05 * cos(a * 7.0 + ph)) * (1.0 + 0.30 * absf(cos(a))); var p := o + b * Vector3(cos(a) * R, 0, sin(a) * R); _stick(st, [p - Vector3.UP * 0.05, p + Vector3(cos(a) * 0.03, 0.15, sin(a) * 0.03)], 0.011, 0.009, Color(0.46, 0.38, 0.30), 4)
func _can(st: SurfaceTool, o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw); var rows := []; var c := Color(0.80, 0.62, 0.12).lerp(Color(0.62, 0.50, 0.20), r.randf())      # the yellow water can of every home
	for q: Array in [[0.0, 0.0], [0.9, 0.0], [1.0, 0.02], [1.0, 0.30], [0.93, 0.335], [0.45, 0.36], [0.0, 0.36]]:
		var row := []; for j in 17: var a := TAU * (j % 16) / 16.0; row.append([o + b * Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.35) * 0.125 * q[0], q[1], signf(sin(a)) * pow(absf(sin(a)), 0.35) * 0.085 * q[0]), Vector3.UP, Vector2(2, 0)]); rows.append(row)
	_smooth(rows, true); _net(st, rows, c); _stick(st, [o + b * Vector3(-0.09, 0.345, 0), o + b * Vector3(-0.05, 0.41, 0), o + b * Vector3(0.03, 0.41, 0), o + b * Vector3(0.06, 0.35, 0)], 0.013, 0.013, c * 0.9, 5, 2.0); _lathe(st, o + b * Vector3(0.095, 0.34, 0), [[0.026, 0.0], [0.026, 0.045], [0.0, 0.05]], Color(0.12, 0.12, 0.13))
func _stool(st: SurfaceTool, o: Vector3) -> void:
	_lathe(st, o + Vector3.UP * 0.20, [[0.0, -0.01], [0.14, 0.0], [0.155, 0.045], [0.12, 0.05], [0.0, 0.035]], Color(0.34, 0.21, 0.13)); for i in 3: var a := TAU * i / 3.0 + 0.4; _stick(st, [o + Vector3(cos(a) * 0.13, 0, sin(a) * 0.13), o + Vector3(cos(a) * 0.08, 0.21, sin(a) * 0.08)], 0.022, 0.026, Color(0.31, 0.19, 0.12), 5)
func _things(k: int) -> SurfaceTool:
	r.seed = 300 + k; var st := _st()
	if k == 0: _wood(st, Vector3(-0.9, 0, 0), 0.3, 34); _can(st, Vector3(0.6, 0, 0.4), 0.7); _can(st, Vector3(0.95, 0, 0.25), 2.0); _gourd(st, Vector3(0.7, 0, -0.35), 1.0); _gourd(st, Vector3(0.98, 0, -0.42), 0.8, Vector3(0, 0, -0.35)); _stool(st, Vector3(1.6, 0, 0.6))
	if k == 1: _hide(st, Vector3(0.3, 0, 0), 0.5, Color(0.52, 0.44, 0.38), Color(0.70, 0.63, 0.55)); _hide(st, Vector3(2.35, 0, 0.5), 1.9, Color(0.36, 0.30, 0.26), Color(0.64, 0.57, 0.50)); _wood(st, Vector3(-1.7, 0, 0.4), 1.4, 22); _gourd(st, Vector3(-0.95, 0, 0.9), 0.9)
	if k == 2:                                                 # a rack with gourds hung to air after the smoke
		var c := Color(0.42, 0.34, 0.27); for x: float in [-0.8, 0.8]: _stick(st, [Vector3(x, -0.3, 0), Vector3(x * 1.02, 0.8, 0.02), Vector3(x * 0.99, 1.38, 0)], 0.034, 0.024, c); _stick(st, [Vector3(x * 0.99, 1.2, 0), Vector3(x * 1.13, 1.42, 0.02)], 0.022, 0.012, c, 4)
		_stick(st, [Vector3(-1.0, 1.24, 0), Vector3(0, 1.21, 0.01), Vector3(1.0, 1.26, 0)], 0.022, 0.017, c); for i in 5: var x := -0.6 + i * 0.3; _stick(st, [Vector3(x, 1.22, 0), Vector3(x, 1.0, 0)], 0.004, 0.004, Color(0.25, 0.14, 0.09), 3); _gourd(st, Vector3(x, 0.60, 0), r.randf_range(0.75, 0.95), Vector3(0, r.randf() * 6.0, 0))
		_stool(st, Vector3(0.5, 0, 0.9)); _can(st, Vector3(-1.2, 0, 0.5), 0.2)
	return st
func _hearth() -> SurfaceTool:
	r.seed = 9; var st := _st()
	for i in 3:
		var a := TAU * i / 3.0 + 0.3; _lathe(st, Vector3(cos(a), 0, sin(a)) * 0.33 + Vector3.UP * -0.05, [[0.0, 0.0], [0.13, 0.02], [0.155, 0.10], [0.12, 0.20], [0.05, 0.245], [0.0, 0.25]], Color(0.30, 0.27, 0.25), Vector3(r.randf_range(-0.2, 0.2), r.randf() * 6, r.randf_range(-0.2, 0.2)), 7)
		_stick(st, [Vector3(cos(a + 1.0), 0.02, sin(a + 1.0)) * 0.95 + Vector3.UP * 0.05, Vector3(cos(a + 1.0), 0, sin(a + 1.0)) * 0.4 + Vector3.UP * 0.07, Vector3(0, 0.12, 0)], 0.042, 0.030, Color(0.36, 0.28, 0.22), 6)
	for i in 5: var a := r.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.16) + Vector3.UP * 0.05; _stick(st, [o - Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * 0.22, o + Vector3(cos(a * 3.0), 0.12, sin(a * 3.0)) * 0.22], 0.026, 0.02, Color(0.07, 0.06, 0.055), 5)
	_lathe(st, Vector3(0, 0.20, 0), [[0.0, 0.0], [0.10, 0.01], [0.17, 0.08], [0.18, 0.15], [0.145, 0.22], [0.16, 0.25], [0.13, 0.25], [0.12, 0.20], [0.0, 0.18]], Color(0.09, 0.08, 0.075)); return st
