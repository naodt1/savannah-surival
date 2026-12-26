class_name Homestead
extends Node3D
## The place itself: a ring of cut thorn, houses along its inside, the cattle's pen in the middle, the worn ground and the ways out.
const R := 38.0; const PEN := 11.5; const CALF := 3.4; const PIECE := 2.0; const GATE := 2.5      # half the width of a gateway
var world: Savanna; var centre: Vector2; var graze: Vector2
var gates: Array[Dictionary] = []        # a: angle, at: middle, inner, outer: a few steps inside and outside
var pen_gate: Vector2; var pen_out: Vector2; var calf: Vector2; var weak: Vector2      # weak: the thin place in the thorns
var houses: Array[Dictionary] = []       # at, yaw, door
var fire: Vector2; var shade: Vector2; var dance: Vector2; var trail := PackedVector2Array(); var trail_gate := 0.0
var shut := 0.0                          # 1: the gateways are closed with branches
var _main := 0.0; var _r := RandomNumberGenerator.new(); var _parts := {}; var _mats := {}
var _leaves: Array[Node3D] = []; var _bars: Array[CollisionShape3D] = []; var _body: StaticBody3D; var _light: OmniLight3D; var _lights := 0.0
func rim(a: float) -> float: return R * (1.0 + 0.035 * sin(a * 2.0 + 0.7) + 0.022 * sin(a * 3.0 + 2.0))
func on(a: float, r: float) -> Vector2: return centre + Vector2.from_angle(a) * r
func v3(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, world.ground(p.x, p.y) + up, p.y)
## A good place near a point: level, dry, few trunks and boulders in the way.
static func site(w: Savanna, around: Vector2, reach := 120.0) -> Vector2:
	var best := around; var least := INF
	for i in 160:
		var p := around + Vector2.from_angle(i * 2.39996) * reach * sqrt(i / 160.0); if Savanna.pool_dist(p) < 95.0 or not Savanna.inside(p, 110.0): continue
		var lo := INF; var hi := -INF; var wet := 0.0; for j in 17: var q := p + Vector2.from_angle(j * 2.39996) * 46.0 * sqrt(j / 17.0); var h := w.ground(q.x, q.y); lo = minf(lo, h); hi = maxf(hi, h); wet += float(w.river(q.x, q.y) < 14.0)
		var bad := (hi - lo) * 2.0 + wet * 20.0 + p.distance_to(around) * 0.02; for o in w.obstacles: if Vector2(o.x, o.y).distance_to(p) < R + 3.0: bad += 0.5 + o.z * 1.5
		if bad < least: least = bad; best = p
	return best
func build() -> void:
	_r.seed = 71; _main = (graze - centre).angle(); _body = StaticBody3D.new(); _body.collision_layer = 3; _body.collision_mask = 0; add_child(_body); _load(); _plan(); await world._breathe()
	world.wear(Vector3(centre.x, centre.y, R + 3.0)); for i in trail.size() - 1: if i > 1: for k in int(trail[i].distance_to(trail[i + 1]) / 1.5): var q := trail[i].move_toward(trail[i + 1], k * 1.5); if k < 24: world.wear(Vector3(q.x, q.y, 1.3))
	world.regrow(); await _yard(); await _houses(); await _fences(); await _trees(); _gates(); _fire(); close(1.0)
func _load() -> void:
	var ps: Node = (load("res://village/parts.scn") as PackedScene).instantiate(); for n: MeshInstance3D in ps.get_children(): _parts[n.name] = n.mesh
	ps.free(); for n: String in ["thorn", "mud", "prop", "yard", "smoke", "flame"]: var m := ShaderMaterial.new(); m.shader = load("res://village/%s.gdshader" % n); _mats[n] = m
	_mats.thorn.set_shader_parameter("twigs", load("res://village/thorn.png")); _mats.mud.set_shader_parameter("mud", load("res://village/mud.png")); _mats.mud.set_shader_parameter("relief", load("res://village/mud_relief.png"))
func _plan() -> void:
	for d: float in [0.0, 2.25, -2.0]: var a := _main + d; var r := rim(a); gates.append({a = a, at = on(a, r), inner = on(a, r - 4.0), outer = on(a, r + 5.0)})
	pen_gate = on(_main, PEN); pen_out = on(_main, PEN + 4.5); weak = on(_main + 3.35, rim(_main + 3.35)); calf = on(_main + 1.7, PEN + CALF + 0.4)
	fire = on(_main - 1.05, 20.5); dance = on(_main + 0.55, 23.0); shade = on(_main - 1.55, 22.0)
	var n := 0; var a := _main + 0.32
	while a < _main + TAU - 0.25 and n < 11:
		var clear := true; for g in gates: if absf(angle_difference(a, g.a)) < 0.27: clear = false
		if clear and absf(angle_difference(a, _main + 3.35)) < 0.17: clear = false
		var p := on(a, rim(a) - _r.randf_range(5.6, 7.4))
		for i in 5: if clear and not world.is_free(p, 3.4): p = p.move_toward(centre, 1.0)      # a trunk or boulder in the way: a little farther in
		if clear and not world.is_free(p, 3.4): clear = false
		if not clear: a += 0.05; continue
		var dir := (centre - p).rotated(_r.randf_range(-0.28, 0.28)).normalized(); var yaw := atan2(dir.x, dir.y); var k := n % 4; var side := 1.0 if k % 2 == 0 else -1.0
		var b := Basis(Vector3.UP, yaw); var o := b * Vector3(-side * 2.6, 0, 3.4); houses.append({at = p, yaw = yaw, kind = k, door = p + Vector2(o.x, o.z)}); n += 1; a += _r.randf_range(0.41, 0.52)
	var way := graze - gates[0].outer as Vector2; var s := Vector2(-way.y, way.x).normalized(); trail = PackedVector2Array([centre, pen_gate, pen_out, gates[0].inner, gates[0].outer])
	for f: float in [0.22, 0.46, 0.72]: trail.append(_clear((gates[0].outer as Vector2) + way * f + s * _r.randf_range(-0.09, 0.09) * way.length()))
	trail.append(graze); for i in 3: trail_gate += trail[i].distance_to(trail[i + 1])
	trail_gate += trail[3].distance_to(gates[0].at)
func _clear(p: Vector2) -> Vector2:
	for i in 30: if world.is_free(p + Vector2.from_angle(i * 2.4) * i * 0.5, 3.0): return p + Vector2.from_angle(i * 2.4) * i * 0.5
	return p
## The bare ground is laid on the corners of the drawn land itself, so that it lies on it without a gap.
func _yard() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var S := Savanna.STEP; var half := Savanna.SIZE / 2; var cells := {}; var ways := []; var wide := []
	for i in range(3, trail.size() - 1): ways.append([trail[i], trail[i + 1]]); wide.append(2.6 if i < 5 else 1.9)
	for g in [gates[1], gates[2]]: ways.append([g.inner, (g.outer as Vector2) + Vector2.from_angle(g.a) * 34.0]); wide.append(1.15)
	var add := func(p: Vector2, r: float) -> void:
		var lo := ((p + Vector2(half - r, half - r)) / S).floor(); var hi := ((p + Vector2(half + r, half + r)) / S).ceil()
		for x in range(int(lo.x), int(hi.x)): for y in range(int(lo.y), int(hi.y)): if (Vector2(x + 0.5, y + 0.5) * S - Vector2(half, half)).distance_to(p) < r + S: cells[Vector2i(x, y)] = true
	add.call(centre, R + 9.0); for w: Array in ways: for k in int((w[0] as Vector2).distance_to(w[1]) / 3.0) + 1: add.call((w[0] as Vector2).move_toward(w[1], k * 3.0), 5.0)
	await world._breathe(); var seen := {}
	for c: Vector2i in cells:
		var q := []; for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var g := c + d
			if not seen.has(g): var x := g.x * S - half; var z := g.y * S - half; seen[g] = seen.size(); st.set_normal(Vector3(world.ground(x - S, z) - world.ground(x + S, z), 2.0 * S, world.ground(x, z - S) - world.ground(x, z + S)).normalized()); st.add_vertex(Vector3(x - centre.x, world.ground(x, z) + 0.012, z - centre.y))
			q.append(seen[g])
		for i: int in [0, 1, 2, 1, 3, 2]: st.add_index(q[i])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.position = Vector3(centre.x, 0, centre.y); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 750.0; m.material_override = _mats.yard; add_child(m)
	var wv := PackedVector4Array(); var ww := PackedFloat32Array(); for i in ways.size(): wv.append(Vector4(ways[i][0].x, ways[i][0].y, ways[i][1].x, ways[i][1].y)); ww.append(wide[i])
	while wv.size() < 8: wv.append(Vector4()); ww.append(1.0)
	var y: ShaderMaterial = _mats.yard; y.set_shader_parameter("village", Vector3(centre.x, centre.y, R)); y.set_shader_parameter("pen", Vector3(centre.x, centre.y, PEN)); y.set_shader_parameter("ways", wv); y.set_shader_parameter("wide", ww); y.set_shader_parameter("count", ways.size()); y.set_shader_parameter("fire", Vector3(fire.x, fire.y, 0)); await world._breathe()
func _mesh(nm: String, mat: String, x: Transform3D, far: float, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = _parts[nm]; m.material_override = _mats[mat]; m.transform = x; m.visibility_range_end = far; add_child(m); if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
func _shape(s: Shape3D, x: Transform3D) -> CollisionShape3D: var c := CollisionShape3D.new(); c.shape = s; c.transform = x; _body.add_child(c); return c
func _houses() -> void:
	var smoke := []; var props := 0
	for h in houses:
		var p: Vector2 = h.at; var b := Basis(Vector3.UP, h.yaw); var low := INF; for i in 6: var q := p + Vector2.from_angle(i * 1.047) * 2.0; low = minf(low, world.ground(q.x, q.y))
		var o := Vector3(p.x, lerpf(low, world.ground(p.x, p.y), 0.5), p.y); _mesh("house%d" % h.kind, "mud", Transform3D(b, o), 720.0); var side := 1.0 if h.kind % 2 == 0 else -1.0
		var box := BoxShape3D.new(); box.size = Vector3(4.9, 2.6, 2.9); _shape(box, Transform3D(b, o + Vector3.UP * 0.4)); var porch := BoxShape3D.new(); porch.size = Vector3(1.5, 2.0, 1.5); _shape(porch, Transform3D(b, o + b * Vector3(-side * 1.6, 0.3, 1.9)))
		for x: float in [-1.4, 0.0, 1.4]: var q := o + b * Vector3(x, 0, 0.1); world.add_obstacle(Vector3(q.x, q.z, 1.75))
		smoke.append(Transform3D(Basis.from_scale(Vector3(1, _r.randf_range(5.0, 8.0), 1)), o + b * Vector3(side * 0.8, 1.72, 0.1)))
		if props % 3 != 2 or props < 3:
			var q := o + b * Vector3(side * 1.9, 0, 3.3); if world.is_free(Vector2(q.x, q.z), 0.8): q.y = world.ground(q.x, q.z); _mesh("yard%d" % (props % 3), "prop", Transform3D(Basis(Quaternion(Vector3.UP, world.normal(q.x, q.z))) * b * Basis(Vector3.UP, _r.randf_range(-0.3, 0.3)), q), 85.0); world.add_obstacle(Vector3(q.x, q.z, 0.9))
		props += 1; await world._breathe()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _card(7); mm.instance_count = 6; for i in 6: mm.set_instance_transform(i, smoke[(i * 2) % smoke.size()] if i < 5 else Transform3D(Basis.from_scale(Vector3(1, 6.0, 1)), v3(fire, 0.4)))
	_smoke = MultiMeshInstance3D.new(); _smoke.multimesh = mm; _smoke.material_override = _mats.smoke; _smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _smoke.custom_aabb = AABB(v3(centre) - Vector3(45, 3, 45), Vector3(90, 18, 90)); _smoke.visibility_range_end = 650.0; add_child(_smoke)
var _smoke: MultiMeshInstance3D; var _flame: MeshInstance3D
func _card(rows: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows: for k: Vector2 in [Vector2(0, i), Vector2(1, i), Vector2(1, i + 1), Vector2(0, i), Vector2(1, i + 1), Vector2(0, i + 1)]: st.set_uv(Vector2(k.x, k.y / rows)); st.add_vertex(Vector3(k.x - 0.5, k.y / rows, 0))
	return st.commit()
## One two-metre piece of thorn between two points of a ring, laid along the slope.
func _piece(a: Vector2, b: Vector2, s: float) -> Transform3D:
	var p := v3(a); var q := v3(b); var d := (q - p) * (1.0 if _r.randf() < 0.5 else -1.0); var z := d.normalized().cross(Vector3.UP).normalized(); return Transform3D(Basis(d / PIECE, Vector3.UP * s * _r.randf_range(0.90, 1.12), z * _r.randf_range(0.9, 1.15)), (p + q) * 0.5 - Vector3.UP * 0.05)
func _fences() -> void:
	var near := {}; var far := []; var thin := []
	var ring := func(o: Vector2, rad: Callable, high: float, solid: float, gap: Callable, sector: int) -> void:
		var a := 0.0; var end := TAU - PIECE / (rad.call(0.0) as float) * 0.4
		while a < end:
			var r: float = rad.call(a); var a2 := a + PIECE / r; var m := a + PIECE / r * 0.5; var kind: int = gap.call(m, r); var p := o + Vector2.from_angle(a) * r; var q := o + Vector2.from_angle(a2) * (rad.call(a2) as float); a = a2; if kind == 1: continue
			var x := _piece(p, q, high)
			if kind == 2: thin.append(x); continue
			var k := sector + (int((m) / TAU * 6.0) if sector == 0 else 0); if not near.has(k): near[k] = []
			near[k].append(x); far.append(x); var c := (p + q) * 0.5; world.add_obstacle(Vector3(c.x, c.y, 0.75)); var s := BoxShape3D.new(); s.size = Vector3(2.15, solid * 2.0, 0.75); _shape(s, Transform3D(Basis(Vector3.UP, -(q - p).angle()), v3(c)))
	ring.call(centre, rim, 1.0, 1.85, func(m: float, r: float) -> int:
		for g in gates: if absf(angle_difference(m, g.a)) * r < GATE: return 1
		return 2 if absf(angle_difference(m, _main + 3.35)) * r < 1.4 else 0, 0)
	ring.call(centre, func(_a: float) -> float: return PEN, 0.78, 0.92, func(m: float, r: float) -> int: return 1 if absf(angle_difference(m, _main)) * r < 2.1 else 0, 10)
	ring.call(calf, func(_a: float) -> float: return CALF, 0.66, 0.95, func(m: float, r: float) -> int: return 1 if absf(angle_difference(m, (shade - calf).angle())) * r < 1.0 else 0, 11)
	for k: int in near:
		var box := AABB(near[k][0].origin, Vector3.ZERO); for x: Transform3D in near[k]: box = box.expand(x.origin)
		box = box.grow(1.6); var one := []; var two := []; for i in near[k].size(): (one if i % 2 else two).append(near[k][i])
		for j in 2: var n := _many("thorn%d" % ((k + j) % 3), one if j else two); n.visibility_range_end = 62.0; n.custom_aabb = box      # all of a stretch changes at the same moment
		var m := _many("mid%d" % (k % 3), near[k]); m.custom_aabb = box; m.visibility_range_begin = 62.0; m.visibility_range_end = 230.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; await world._breathe()
	var f := _many("far", far); f.visibility_range_begin = 230.0; f.visibility_range_end = 750.0; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _many("weak", thin).visibility_range_end = 70.0; var w := _many("weakfar", thin); w.visibility_range_begin = 70.0; w.visibility_range_end = 400.0
func _many(nm: String, x: Array) -> MultiMeshInstance3D: var n := world._multi(_parts[nm], x, self); n.material_override = _mats.thorn; return n
func _trees() -> void:
	var at := []; for t: Array in [[shade, 0, 1.05], [on(_main + 2.9, 21.0), 1, 0.85], [on(_main + 0.9, R + 9.0), 2, 1.0], [on(_main - 2.6, R + 12.0), 0, 0.95]]:
		if world.is_free(t[0], 2.2): world.plant(t[0], t[1], t[2], _r.randf() * TAU); at.append(world.trees[-1][0]); await world._breathe()
	if at.is_empty(): return
	var n := world._multi(world._acacia(3, 2), at, self); n.visibility_range_begin = 235.0; n.visibility_range_end = 900.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## A gateway is closed by dragging cut branches into it: two heaps that stand beside the gap by day.
func _gates() -> void:
	var all := gates.duplicate(); all.append({a = _main, at = pen_gate, small = true})
	for g in all:
		var small: bool = g.has("small"); var n := Node3D.new(); n.position = v3(g.at); n.rotation.y = -(g.a as float) - PI / 2; add_child(n); _leaves.append(n); n.set_meta("wide", 1.9 if small else GATE)
		for s: float in [-1.0, 1.0]:
			for lv in 2:
				var m := MeshInstance3D.new(); m.mesh = _parts[("thorn1" if s > 0.0 else "thorn2") if lv == 0 else "mid1"]; m.material_override = _mats.thorn; m.set_meta("side", s); m.scale = Vector3((1.0 if small else 1.3) * s, 0.8 if small else 0.98, 0.9); n.add_child(m)
				if lv == 0: m.visibility_range_end = 62.0
				else: m.visibility_range_begin = 62.0; m.visibility_range_end = 400.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := BoxShape3D.new(); b.size = Vector3(4.2 if small else 5.4, 2.3 if small else 3.6, 0.7); _bars.append(_shape(b, Transform3D(Basis(Vector3.UP, n.rotation.y), v3(g.at))))
## 0 open, 1 closed; in between somebody is dragging the branches.
func close(q: float) -> void:
	shut = q; for n in _leaves:
		var w: float = n.get_meta("wide"); for m: Node3D in n.get_children(): var s: float = m.get_meta("side"); m.position = Vector3(lerpf(w * 1.35, w * 0.48, q) * s, 0, lerpf(1.35, 0.0, q)); m.rotation.y = lerpf(0.7, 0.0, q) * s
	for c in _bars: if c.disabled != (q < 0.6): c.set_deferred("disabled", q < 0.6)
func _fire() -> void:
	_mesh("hearth", "prop", Transform3D(Basis(), v3(fire)), 90.0); world.add_obstacle(Vector3(fire.x, fire.y, 0.8)); _flame = MeshInstance3D.new(); _flame.mesh = _card(1); _flame.material_override = _mats.flame; _flame.transform = Transform3D(Basis.from_scale(Vector3(0.75, 0.85, 1)), v3(fire, 0.05)); _flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _flame.visibility_range_end = 420.0; _flame.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2)); add_child(_flame)
	_light = OmniLight3D.new(); _light.light_color = Color(1.0, 0.50, 0.17); _light.omni_range = 17.0; _light.omni_attenuation = 1.0; _light.position = v3(fire, 0.95); _light.distance_fade_enabled = true; _light.distance_fade_begin = 130.0; _light.distance_fade_length = 60.0; _light.light_specular = 0.2; _light.visible = false; add_child(_light)
## Smoke in the mornings and evenings, fire after dark.
func burn(hour: float) -> void:
	var s := smoothstep(5.2, 6.4, hour) * (1.0 - smoothstep(8.2, 9.6, hour)) + smoothstep(16.8, 18.2, hour) * (1.0 - smoothstep(20.0, 21.5, hour)); var out := 1.0 - 0.9 * smoothstep(0.1, 0.6, Weather.rain); s *= out; _mats.smoke.set_shader_parameter("amount", s * lerpf(0.35, 1.0, Savanna.daylight)); _smoke.visible = s > 0.02
	var f := maxf(1.0 - smoothstep(0.15, 0.75, Savanna.daylight), s * 0.55) * (1.0 if hour > 12.0 or hour > 4.5 else 0.72) * out; _flame.visible = f > 0.03; _mats.flame.set_shader_parameter("amount", f); _light.visible = f > 0.03 and Savanna.daylight < 0.8; _lights = f; _mats.mud.set_shader_parameter("glow", (1.0 - smoothstep(0.1, 0.6, Savanna.daylight)) * (smoothstep(17.0, 18.5, hour) * (1.0 - smoothstep(20.5, 22.0, hour)) + smoothstep(4.8, 5.8, hour) * (1.0 - smoothstep(6.5, 7.5, hour))))
func flicker() -> void:
	if _light.visible: var t := Time.get_ticks_msec() * 0.001; _light.light_energy = _lights * 6.5 * (0.86 + 0.09 * sin(t * 9.1) + 0.07 * sin(t * 15.7 + 1.0) + 0.05 * sin(t * 31.0))
