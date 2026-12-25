class_name Flora
extends Node3D
## Everything that grows or stands on the plain besides grass and acacias.
var world: Savanna
var _r := RandomNumberGenerator.new()
func _mat(n: String) -> ShaderMaterial: return world._shader(n)
func _free(p: Vector2, gap: float) -> bool:
	if p.length() < 12.0 or Savanna.pool_dist(p) < 13.0 or world.river(p.x, p.y) < 5.5 or p.distance_to(Savanna.DEN) < 12.0 or not Savanna.inside(p, 8.0) or Savanna.kept_clear(p) or world.flooded(p): return false
	return world.is_free(p, gap)
func _spot(gap: float, span := 1330.0) -> Vector2:
	for i in 60:
		var p := Vector2(_r.randf_range(-span, span), _r.randf_range(-span, span))
		if _free(p, gap): return p
	return Vector2(INF, INF)
func _put(m: Mesh, p: Vector2, s: float, sink := 0.0, far := 0.0, solid := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m; n.position = Vector3(p.x, world.height(p.x, p.y) - sink, p.y); n.rotation.y = _r.randf() * TAU; n.scale = Vector3.ONE * s
	if far > 0.0: n.visibility_range_end = far; n.visibility_range_end_margin = 12.0; n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(n)
	if solid > 0.0:
		var b := StaticBody3D.new(); b.collision_layer = 2; var c := CollisionShape3D.new(); var y := CylinderShape3D.new(); y.radius = solid; y.height = 3.0; c.shape = y; c.position = n.position + Vector3.UP; b.add_child(c); add_child(b); world.add_obstacle(Vector3(p.x, p.y, solid + 0.1))
	return n
## Called by the land when it is ready for it, in small steps.
func grow() -> void:
	_r.seed = 77
	# wild figs
	var bao := [_fig(1), _fig(2)]
	for q in [Vector2(-34, 30), Vector2(58, 52), Vector2(-92, -28), Vector2(118, -60), Vector2(-60, 120), Vector2(12, -128), Vector2(150, 95), Vector2(-150, 60), Vector2(-340, 330), Vector2(-318, 318), Vector2(-356, 352), Vector2(-330, 362), Vector2(-372, 322), Vector2(-305, 345), Vector2(-350, 296), Vector2(-388, 350), Vector2(210, 160), Vector2(400, -260), Vector2(-460, -90), Vector2(330, 520), Vector2(-250, -520), Vector2(540, 180), Vector2(120, -540), Vector2(-540, 480), Vector2(-700, 420), Vector2(-1020, 330), Vector2(-240, 760), Vector2(420, 860), Vector2(700, 960), Vector2(-760, 1010), Vector2(-300, 1230), Vector2(60, 1270), Vector2(1100, 1000), Vector2(1010, 420), Vector2(-1080, -160), Vector2(620, -720), Vector2(300, -860), Vector2(-480, -930)]:
		if _free(q, 3.0): var s := _r.randf_range(0.85, 1.25); _put(bao[_r.randi() % 2], q, s, 0.2, 0.0, 1.55 * s)
	# termite mounds
	var mounds := [_mound(1), _mound(2), _mound(3)]
	for i in 700:
		await world._breathe()
		var p := _spot(2.5)
		if p.is_finite(): var s := _r.randf_range(0.6, 1.5); _put(mounds[i % 3], p, s, 0.05, 170.0, 0.62 * s)
	# dead trees and fallen trunks
	var dead := [_dead(5), _dead(9)]; var logs := [_log(3), _log(6)]
	for i in 210:
		await world._breathe()
		var p := _spot(4.0)
		if p.is_finite(): _put(dead[i % 2], p, _r.randf_range(0.8, 1.25), 0.1, 260.0, 0.26)
	for i in 210:
		await world._breathe()
		var p := _spot(4.0)
		if p.is_finite(): var n := _put(logs[i % 2], p, _r.randf_range(0.8, 1.2), 0.0, 150.0); world.add_obstacle(Vector3(p.x, p.y, 0.9)); n.rotation.x = 0.0
	# bushes: loose on the plain, thick along the river
	var bush := [_bush(1), _bush(2), _bush(3)]
	for i in 2500:
		await world._breathe()
		var p := _spot(1.2)
		if p.is_finite(): _shrub(bush[i % 3], p, _r.randf_range(0.6, 1.5), 110.0)
	for i in 640:
		await world._breathe()
		var z := _r.randf_range(-1040, 620); var p := Vector2(world.river_x(z) + _r.randf_range(7.5, 13.0) * (1.0 if _r.randf() < 0.5 else -1.0), z)
		if _free(p, 1.0): _shrub(bush[i % 3], p, _r.randf_range(0.9, 1.9), 125.0)
	await _groves(bush); _reeds(); await world._breathe(); _scrub(); await world._breathe(); await _far_bush()
## Clumps, the way they really stand: a few acacias together with bush under them, and thickets around old termite mounds. The Short Grass stays open.
func _groves(bush: Array) -> void:
	_r.seed = 4242
	for g in 520:
		await world._breathe()
		var c := _spot(6.0, 1310.0); if not c.is_finite() or Savanna.plain(c) > 0.5 and _r.randf() < 0.72: continue
		for i in _r.randi_range(3, 6):
			var p := c + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(1.0, 15.0)
			if _free(p, 4.2) and p.distance_to(Savanna.DEN) > 20.0 and world.river(p.x, p.y) > 9.0: world.plant(p, _r.randi() % 4, _r.randf_range(0.6, 1.4), _r.randf() * TAU)
		for i in _r.randi_range(4, 8):
			var p := c + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(1.0, 13.0); if _free(p, 0.9): _shrub(bush[i % 3], p, _r.randf_range(0.7, 1.9), 115.0)
	for g in 820:
		await world._breathe()
		var c := _spot(3.0, 1320.0); if not c.is_finite() or Savanna.plain(c) > 0.5 and _r.randf() < 0.72: continue
		for i in _r.randi_range(4, 9):
			var p := c + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(0.5, 6.0); if _free(p, 0.7): _shrub(bush[i % 3], p, _r.randf_range(0.7, 2.1), 115.0)
## A bush, and the light version of it that is drawn once it is far away.
var _bushes := {}
func _shrub(m: Mesh, p: Vector2, s: float, far: float) -> void:
	var n := _put(m, p, s, 0.08, far); n.add_to_group("bush_near"); var k := Vector2i((p / 90.0).floor()); if not _bushes.has(k): _bushes[k] = []
	_bushes[k].append(Transform3D(Basis(Vector3.UP, n.rotation.y).scaled(Vector3(s, s * 1.05, s)), n.position + Vector3.UP * 0.55 * s))
func _far_bush() -> void:
	for k in _bushes:
		await world._breathe()
		var o := Vector3((k.x + 0.5) * 90.0, 0, (k.y + 0.5) * 90.0); o.y = world.height(o.x, o.z); var x := []
		for t: Transform3D in _bushes[k]: x.append(Transform3D(t.basis, t.origin - o))
		var n := world._multi(_clump, x, self); n.position = o; n.add_to_group("bush_far"); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_begin = 112.0; n.visibility_range_end = 620.0
	_bushes.clear()
var _clump: Mesh
## Bush on the far hillsides: seen, never reached.
func _scrub() -> void:
	var t := _st()
	for k in 26:
		var d := Vector3(_r.randfn(), absf(_r.randfn()) * 0.8, _r.randfn()).normalized(); var b := Basis.from_euler(Vector3(_r.randf_range(-1.3, 1.3), _r.randf() * TAU, _r.randf_range(-1.3, 1.3))) * _r.randf_range(0.42, 0.62); var col := Color(_r.randf(), clampf(d.y, 0, 1) * 0.8, 0)
		for w in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: t.set_color(col); t.set_normal((d + Vector3.UP * 0.6).normalized()); t.set_uv(Vector2(w[0], w[1]) * 0.5 + Vector2(0.5, 0.5)); t.add_vertex(d * Vector3(0.75, 0.55, 0.75) + b * Vector3(w[0], 0, w[1]))
	var s := t.commit(); s.surface_set_material(0, _mat("leaves")); _clump = s; var x := []
	while x.size() < 4200:
		var p := Vector2(_r.randf_range(-1434, 1434), _r.randf_range(-1434, 1434))
		if maxf(absf(p.x), absf(p.y)) < 1320.0 or p.y < Savanna.mbagathi_z(p.x) + 20.0 or world._n2.get_noise_2d(p.x * 0.35, p.y * 0.35) < _r.randf_range(-0.25, 0.25): continue
		x.append(Transform3D(Basis(Vector3.UP, _r.randf() * TAU).scaled(Vector3(_r.randf_range(0.7, 1.8), _r.randf_range(0.7, 1.5), _r.randf_range(0.7, 1.8))), Vector3(p.x, world.height(p.x, p.y) + 0.3, p.y)))
	world._multi(s, x, self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _leafy(st: SurfaceTool, c: Vector3, rad: float, n: int, low: float) -> void:
	for k in n:
		var d := Vector3(_r.randfn(), _r.randfn() * 0.8 + 0.25, _r.randfn()).normalized(); var p := c + d * rad * pow(_r.randf(), 0.35) * Vector3(1.0, 0.8, 1.0); p.y = maxf(p.y, low)
		var b := Basis.from_euler(Vector3(_r.randf_range(-1.2, 1.2), _r.randf() * TAU, _r.randf_range(-1.2, 1.2))) * _r.randf_range(0.17, 0.30); var col := Color(_r.randf(), clampf((p.y - c.y) / rad * 0.5 + 0.5, 0, 1), 0)
		for w in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_color(col); st.set_normal((d + Vector3.UP * 0.6).normalized()); st.set_uv(Vector2(w[0], w[1]) * 0.5 + Vector2(0.5, 0.5)); st.add_vertex(p + b * Vector3(w[0], 0, w[1]))
func _two(wood: SurfaceTool, leaf: SurfaceTool, bark := Color(1, 1, 1)) -> ArrayMesh:
	var m := wood.commit(); var b := _mat("bark"); b.set_shader_parameter("tint", bark); m.surface_set_material(0, b)
	if leaf: leaf.commit(m); m.surface_set_material(1, _mat("leaves"))
	return m
func _st() -> SurfaceTool: var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); return s
func _bush(sd: int) -> ArrayMesh:
	_r.seed = sd * 31; var w := _st(); var l := _st()
	for i in 6:
		var a := TAU * i / 6.0 + _r.randf(); var e := Vector3(cos(a) * _r.randf_range(0.3, 0.8), _r.randf_range(0.55, 1.15), sin(a) * _r.randf_range(0.3, 0.8)); world._tube(w, [Vector3(0, -0.1, 0), e * 0.5 + Vector3(0, 0.1, 0), e], [0.035, 0.024, 0.01]); _leafy(l, e * 0.85, 0.48, 44, 0.12)
	return _two(w, l)
## A wild fig, the mugumo: several stems grown into one, roots over the ground, and a low, wide, dark crown with roots hanging from it.
func _fig(sd: int) -> ArrayMesh:
	_r.seed = sd * 97; var w := _st(); var l := _st(); var H := _r.randf_range(7.0, 8.2); var stems := 5
	for i in stems:
		var a := TAU * i / stems + _r.randf_range(-0.3, 0.3); var d := Vector3(cos(a), 0, sin(a)); var top := d * _r.randf_range(1.2, 1.7) + Vector3(0, H * _r.randf_range(0.36, 0.46), 0)
		world._tube(w, [d * 1.5 - Vector3(0, 0.6, 0), d * 0.95 + Vector3(0, 0.25, 0), d * 0.55 + Vector3(0, H * 0.18, 0), top], [0.72, 0.62, 0.52, 0.34])
		world._tube(w, [d * 0.8 + Vector3(0, 0.55, 0), d * 1.9 + Vector3(0, 0.16, 0), d.rotated(Vector3.UP, 0.25) * _r.randf_range(2.8, 3.6) - Vector3(0, 0.2, 0)], [0.34, 0.20, 0.07])      # a root that runs out over the ground
		for k in 3:
			var b := a + (k - 1) * 0.62 + _r.randf_range(-0.2, 0.2); var o := Vector3(cos(b), 0, sin(b)); var R := _r.randf_range(4.0, 6.4); var e := o * R + Vector3(0, H * _r.randf_range(0.62, 0.86), 0); var m := top.lerp(e, 0.5) + Vector3(0, 0.45, 0)
			world._tube(w, [top - Vector3(0, 0.2, 0), m, e], [0.27, 0.16, 0.06]); _crown(l, e, 1.75, 120, H); _crown(l, m + Vector3(0, 1.1, 0), 1.7, 90, H)
			if k == 1 and i % 2 == 0: var g := top.lerp(m, 0.7); world._tube(w, [g, Vector3(g.x, g.y * 0.55, g.z) + o * 0.18 + Vector3(0.05, 0, 0.08), Vector3(g.x, 0.7, g.z) - o * 0.1, Vector3(g.x, -0.3, g.z)], [0.05, 0.035, 0.05, 0.13])      # a hanging root that has reached the earth
	for i in 8: var a := TAU * i / 8.0; var c := _r.randf_range(0.6, 3.6); _crown(l, Vector3(cos(a) * c, H * _r.randf_range(0.84, 0.98) - c * 0.12, sin(a) * c), 1.9, 120, H)
	var out := _two(w, l, Color(1.38, 1.27, 1.14)); var green := (out.surface_get_material(1) as ShaderMaterial).duplicate() as ShaderMaterial; green.set_shader_parameter("dark", 0.66); green.set_shader_parameter("kind", 2); out.surface_set_material(1, green); return out
func _crown(l: SurfaceTool, at: Vector3, big: float, n: int, H: float) -> void:
	for k in n:
		var d := Vector3(_r.randfn(), _r.randfn() * 0.8 + 0.12, _r.randfn()).normalized(); var c := at + d * big * pow(_r.randf(), 0.3) * Vector3(1.0, 0.68, 1.0)
		var b := Basis.from_euler(Vector3(_r.randf_range(-1.1, 1.1), _r.randf() * TAU, _r.randf_range(-1.1, 1.1))) * _r.randf_range(0.34, 0.54); var col := Color(_r.randf(), clampf((c.y - H * 0.4) / (H * 0.75), 0, 1) * 0.55, 0)
		for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: l.set_color(col); l.set_normal((d + Vector3.UP * 0.7).normalized()); l.set_uv(Vector2(q[0], q[1]) * 0.5 + Vector2(0.5, 0.5)); l.add_vertex(c + b * Vector3(q[0], 0, q[1]))
func _dead(sd: int) -> ArrayMesh:
	_r.seed = sd * 13; var w := _st(); var H := _r.randf_range(3.6, 4.8); var f := Vector3(_r.randf_range(-0.4, 0.4), H * 0.45, _r.randf_range(-0.4, 0.4)); world._tube(w, [Vector3(0, -0.5, 0), Vector3(0.05, 0.4, 0), f], [0.32, 0.22, 0.15])
	for i in 5:
		var a := TAU * i / 5.0 + _r.randf(); var e := f + Vector3(cos(a) * _r.randf_range(0.8, 1.9), H * _r.randf_range(0.25, 0.55), sin(a) * _r.randf_range(0.8, 1.9)); var m := f.lerp(e, 0.5) + Vector3(_r.randf_range(-0.2, 0.2), -0.12, 0.1); world._tube(w, [f - Vector3(0, 0.1, 0), m, e], [0.11, 0.07, 0.025])
		for k in 3: var b := a + _r.randf_range(-1.3, 1.3); var s := m.lerp(e, _r.randf_range(0.3, 0.9)); world._tube(w, [s, s + Vector3(cos(b) * 0.3, 0.25, sin(b) * 0.3), s + Vector3(cos(b) * 0.7, _r.randf_range(0.3, 0.8), sin(b) * 0.7)], [0.035, 0.022, 0.008])
	return _two(w, null, Color(1.9, 1.75, 1.6))
func _log(sd: int) -> ArrayMesh:
	_r.seed = sd * 7; var w := _st(); world._tube(w, [Vector3(-1.6, 0.16, 0), Vector3(-1.5, 0.18, 0), Vector3(0, 0.20, 0.12), Vector3(1.5, 0.15, -0.05), Vector3(2.2, 0.20, -0.25)], [0.02, 0.27, 0.23, 0.16, 0.04]); world._tube(w, [Vector3(0.4, 0.25, 0.05), Vector3(0.7, 0.65, 0.4), Vector3(0.9, 0.85, 0.8)], [0.09, 0.05, 0.015]); return _two(w, null, Color(1.7, 1.55, 1.4))
func _mound(sd: int) -> ArrayMesh:
	var nz := FastNoiseLite.new(); nz.seed = sd; nz.frequency = 0.9; nz.fractal_octaves = 3; var st := _st(); var seg := 18; var rows := 16; var H := 2.1; var P := []
	for i in rows + 1:
		var t := float(i) / rows; var row := []
		for j in seg: var a := TAU * j / seg; var d := Vector3(cos(a), 0, sin(a)); var q := 0.72 * pow(1.0 - t, 0.72) * (0.75 + 0.25 * cos(t * 9.0)) + 0.03; var n := nz.get_noise_3d(d.x * 1.2, t * 3.0, d.z * 1.2); row.append(d * q * (1.0 + n * 0.55) + Vector3(nz.get_noise_1d(t * 2.0) * 0.16, t * H * (1.0 + 0.12 * n) - 0.1, nz.get_noise_1d(t * 2.0 + 50.0) * 0.16))
		P.append(row)
	for i in rows:
		for j in seg:
			var k := (j + 1) % seg
			for v in [P[i][j], P[i][k], P[i + 1][k], P[i][j], P[i + 1][k], P[i + 1][j]]: st.set_smooth_group(0); st.add_vertex(v)
	st.index(); st.generate_normals(); var m := st.commit(); var mt := _mat("rock"); mt.set_shader_parameter("tint", Color(0.88, 0.70, 0.55)); m.surface_set_material(0, mt); return m
func _reeds() -> void:
	var x := []
	for w in Savanna.pools:
		for i in int(2600 * w.w):
			var a := _r.randf() * TAU; var d := _r.randf_range(8.2, 13.0) * w.w; var p := Vector2(w.x, w.y) + Vector2.from_angle(a) * d; var h := world.height(p.x, p.y)
			if h - w.z < -1.85 or h - w.z > -0.95 or world._n2.get_noise_2d(p.x * 1.4, p.y * 1.4) < -0.02 or sin(a * 2.0 + 0.7) < -0.55: continue
			var s := _r.randf_range(0.9, 1.7); x.append(Transform3D(Basis(Vector3.UP, _r.randf() * TAU).scaled(Vector3(1.0, s, 1.0)), Vector3(p.x, h - 0.05, p.y)))
	var n := world._multi(world._tuft_far, x, self); var m := _mat("grass"); m.set_shader_parameter("reed", 1.0); n.material_override = m
