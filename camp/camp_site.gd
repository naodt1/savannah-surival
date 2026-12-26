class_name CampSite
extends Node3D
## The camp itself: four safari tents on wooden decks round a fire, a table under an awning, the kitchen, a washing line. Built once when the game loads.
const HW := 1.75; const WALL := 1.55; const RIDGE := 2.7; const BACK := -2.3; const FRONT := 1.9; const PORCH := 3.45      # a tent in metres: half its width, heights, from back to front; the front is +Z
const GREEN := Color(0.47, 0.45, 0.33); const SAND := Color(0.80, 0.73, 0.58); const TRIM := Color(0.34, 0.25, 0.17); const TEAK := Color(0.52, 0.38, 0.25); const IRON := Color(0.10, 0.10, 0.10)
var world: Savanna; var C: Vector2; var out: Vector2      # the middle, and which way the track lies
var tents: Array[Dictionary] = []       # at, yaw, x (Transform3D of the deck's top), body, open, shut, lamp, mark, shake
var chairs: Array[Dictionary] = []      # at, yaw, n: 0-5 round the fire, 6-9 at the table
var box_at: Vector2; var grill_at: Vector2; var table_at: Vector2
var blocks: Array[Vector3] = []         # what hides a lion: x, z, radius
var _mat := ShaderMaterial.new(); var _st: SurfaceTool; var _r := RandomNumberGenerator.new(); var _body: StaticBody3D
var _flame: MeshInstance3D; var _smoke: MeshInstance3D; var _light: OmniLight3D; var _much := 0.0; var _lamps: Array[MeshInstance3D] = []; var _box: Node3D; var _spill: MeshInstance3D; var _yard_mat := ShaderMaterial.new()
## x to the right, y towards the track, seen from the fire.
func on(x: float, y: float) -> Vector2: return C + Vector2(-out.y, out.x) * x + out * y
func v3(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, world.ground(p.x, p.y) + up, p.y)
static func yaw_to(d: Vector2) -> float: return atan2(d.x, d.y)      # for things whose front is +Z
func build() -> void:
	_r.seed = 5; _mat.shader = load("res://camp/camp.gdshader"); _body = StaticBody3D.new(); _body.collision_layer = 3; _body.collision_mask = 0; add_child(_body)
	box_at = on(10.6, 6.4); grill_at = on(8.6, 6.9); table_at = on(-9.8, 5.6)
	world.wear(Vector3(C.x, C.y, 10.5)); for q: Vector2 in [on(-9.8, 5.6), on(9.4, 6.0), on(-6.5, 13.0), on(6.5, 13.0)]: world.wear(Vector3(q.x, q.y, 4.2))
	for k in 9: var q := on(0, 12.0 + k * 2.2); world.wear(Vector3(q.x, q.y, 1.7))
	world.regrow(); _yard(); await world._breathe(); _tents(); await world._breathe(); _fire(); _chairs(); await world._breathe(); _awning(); _kitchen(); _washing(); await world._breathe()

# ---------------------------------------------------------------- drawing with triangles
func _new() -> void: _st = SurfaceTool.new(); _st.begin(Mesh.PRIMITIVE_TRIANGLES)
func _done(far := 0.0, x := Transform3D(), shadow := true) -> MeshInstance3D:
	_st.index(); var m := MeshInstance3D.new(); m.mesh = _st.commit(); m.material_override = _mat; m.transform = x; m.visibility_range_end = far; if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m); return m
## A sheet of something: f(u, v) gives the place, free(u, v) how much it may move.
func _sheet(f: Callable, nu: int, nv: int, col: Color, made := 0.0, glow := 0.0, free := Callable()) -> void:
	var g := []; var uv := []
	for i in nu + 1:
		var row := []; var ru := []
		for j in nv + 1: row.append(f.call(i / float(nu), j / float(nv))); ru.append(Vector2.ZERO)
		g.append(row); uv.append(ru)
	for i in nu + 1: for j in nv + 1: uv[i][j] = Vector2(0.0 if i == 0 else uv[i - 1][j].x + (g[i][j] as Vector3).distance_to(g[i - 1][j]), 0.0 if j == 0 else uv[i][j - 1].y + (g[i][j] as Vector3).distance_to(g[i][j - 1]))
	for i in nu: for j in nv: for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
		var a := i + k.x; var b := j + k.y; var du: Vector3 = g[mini(a + 1, nu)][b] - g[maxi(a - 1, 0)][b]; var dv: Vector3 = g[a][mini(b + 1, nv)] - g[a][maxi(b - 1, 0)]; var n := dv.cross(du).normalized() if du.length() > 0.0 and dv.length() > 0.0 else Vector3.UP
		_st.set_normal(n); _st.set_color(Color(col, free.call(a / float(nu), b / float(nv)) if free.is_valid() else 0.0)); _st.set_uv(uv[a][b]); _st.set_uv2(Vector2(made, glow)); _st.add_vertex(g[a][b])
func _box_(at: Vector3, s: Vector3, col: Color, made := 1.0, b := Basis()) -> void:
	for k in 6:
		var n := Vector3.ZERO; n[k / 2] = 1.0 if k % 2 else -1.0; var u := Vector3.ZERO; u[(k / 2 + 1) % 3] = 1.0; var v := n.cross(u); var long := absf(u.dot(s)) >= absf(v.dot(s))
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var p := (n + u * q.x + v * q.y) * s * 0.5; var a := p.dot(u); var c := p.dot(v); _st.set_normal(b * n); _st.set_color(Color(col, 0.0)); _st.set_uv((Vector2(a, c) if long else Vector2(c, a)) + Vector2(at.x + at.z, at.z * 0.37)); _st.set_uv2(Vector2(made, 0)); _st.add_vertex(at + b * p)
func _stick(a: Vector3, b: Vector3, r: float, col: Color, made := 1.0, seg := 7, r2 := -1.0) -> void:
	var d := (b - a).normalized(); var s := d.cross(Vector3(0.31, 0.12, 0.94)).normalized(); var w := s.cross(d); if r2 < 0.0: r2 = r
	for j in seg: for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		var t := TAU * (j + k.x) / seg; var e := s * cos(t) + w * sin(t); _st.set_normal(e); _st.set_color(Color(col, 0.0)); _st.set_uv(Vector2(k.y * a.distance_to(b), (j + k.x) / seg * r * 6.0)); _st.set_uv2(Vector2(made, 0)); _st.add_vertex((a if k.y < 0.5 else b) + e * (r if k.y < 0.5 else r2))
## A turned thing: pots, mugs, bottles, lanterns. Each ring is Vector2(radius, height).
func _turned(at: Vector3, rings: Array, col: Color, made := 2.0, seg := 12) -> void:
	_sheet(func(u: float, v: float) -> Vector3: var q: Vector2 = rings[roundi(v * (rings.size() - 1))]; return at + Vector3(cos(u * TAU) * q.x, q.y, sin(u * TAU) * q.x), seg, rings.size() - 1, col, made)
func _lantern(at: Vector3) -> void:
	_turned(at, [Vector2(0.0, 0), Vector2(0.075, 0), Vector2(0.08, 0.035), Vector2(0.045, 0.05)], IRON); _turned(at, [Vector2(0.045, 0.05), Vector2(0.062, 0.10), Vector2(0.045, 0.17)], Color(1.0, 0.80, 0.50), 3.0); _turned(at, [Vector2(0.05, 0.17), Vector2(0.055, 0.19), Vector2(0.02, 0.23), Vector2(0.0, 0.235)], IRON)
	for s in [-1.0, 1.0]: _stick(at + Vector3(s * 0.075, 0.03, 0), at + Vector3(s * 0.07, 0.24, 0), 0.004, IRON, 2.0, 4); _stick(at + Vector3(s * 0.07, 0.24, 0), at + Vector3(0, 0.31, 0), 0.004, IRON, 2.0, 4)

# ---------------------------------------------------------------- the ground
func _yard() -> void:
	var S := Savanna.STEP; var half := Savanna.SIZE / 2; var cells := {}; var seen := {}; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var road := on(0, 33)
	var ways := [[on(0, 9), road, 1.9], [on(-6.5, 13), on(0, 21), 1.7], [on(6.5, 13), on(0, 21), 1.7], [on(0, 3), on(-9.8, 5.6), 2.8], [on(0, 3), on(9.4, 6.0), 2.8]]
	var add := func(p: Vector2, r: float) -> void:
		var lo := ((p + Vector2(half - r, half - r)) / S).floor(); var hi := ((p + Vector2(half + r, half + r)) / S).ceil()
		for x in range(int(lo.x), int(hi.x)): for y in range(int(lo.y), int(hi.y)): if (Vector2(x + 0.5, y + 0.5) * S - Vector2(half, half)).distance_to(p) < r + S: cells[Vector2i(x, y)] = true
	add.call(C, 19.0); for w: Array in ways: for k in int((w[0] as Vector2).distance_to(w[1]) / 3.0) + 1: add.call((w[0] as Vector2).move_toward(w[1], k * 3.0), 5.5)
	for c: Vector2i in cells:
		var q := []; for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var g := c + d
			if not seen.has(g): var x := g.x * S - half; var z := g.y * S - half; seen[g] = seen.size(); st.set_normal(world.normal(x, z)); st.add_vertex(Vector3(x - C.x, world.ground(x, z) + 0.012, z - C.y))
			q.append(seen[g])
		for i: int in [0, 1, 2, 1, 3, 2]: st.add_index(q[i])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.position = Vector3(C.x, 0, C.y); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 600.0; _yard_mat.shader = load("res://village/yard.gdshader"); m.material_override = _yard_mat; add_child(m)
	var wv := PackedVector4Array(); var ww := PackedFloat32Array(); for w: Array in ways: wv.append(Vector4(w[0].x, w[0].y, w[1].x, w[1].y)); ww.append(w[2])
	while wv.size() < 8: wv.append(Vector4()); ww.append(1.0)
	for k: Array in [["village", Vector3(C.x, C.y, 8.5)], ["pen", Vector3(9e4, 9e4, 1.0)], ["ways", wv], ["wide", ww], ["count", ways.size()], ["fire", Vector3(C.x, C.y, 0)]]: _yard_mat.set_shader_parameter(k[0], k[1])

# ---------------------------------------------------------------- tents
func _tents() -> void:
	var made := _tent()
	for l: Vector2 in [Vector2(-11.0, -3.4), Vector2(-4.6, -10.6), Vector2(4.6, -10.6), Vector2(11.0, -3.4)]:
		var at := on(l.x, l.y); var yaw := yaw_to(C - at) + _r.randf_range(-0.10, 0.10); var b := Basis(Vector3.UP, yaw); var top := -INF
		for q: Vector2 in [Vector2(-2.2, BACK), Vector2(2.2, BACK), Vector2(-2.2, PORCH), Vector2(2.2, PORCH), Vector2(0, 0)]: var o := b * Vector3(q.x, 0, q.y); top = maxf(top, world.ground(at.x + o.x, at.y + o.z))
		var x := Transform3D(b, Vector3(at.x, top + 0.14, at.y)); var t := {at = at, yaw = yaw, x = x, shake = 0.0, lit = 0.0, body = null, open = null, shut = null}
		for k: Array in [["body", 520.0], ["open", 120.0], ["shut", 520.0], ["rope", 60.0], ["in", 60.0]]:
			var m := MeshInstance3D.new(); m.mesh = made[k[0]]; m.material_override = _mat; m.transform = x; m.visibility_range_end = k[1]; if k[0] in ["rope", "in"]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m); t[k[0]] = m
		var foot := x * Vector3(0, 0, PORCH + 0.6); var drop := maxf(x.origin.y - world.ground(foot.x, foot.z), 0.0); t.steps = maxi(int(drop / 0.24), 0); _new()      # as many steps as it takes to come down
		for n in t.steps: var y: float = -drop * (n + 1.0) / (t.steps + 1.0); var z: float = PORCH + 0.22 + n * 0.30; _box_(Vector3(0, y, z), Vector3(1.3, 0.05, 0.31), TEAK); for sx: float in [-0.6, 0.6]: _box_(Vector3(sx, y - 0.45, z), Vector3(0.05, 0.86, 0.24), TEAK.darkened(0.3))
		if t.steps > 0: _done(160.0, x)
		var lamp := OmniLight3D.new(); lamp.light_color = Color(1.0, 0.62, 0.30); lamp.omni_range = 5.5; lamp.position = x * Vector3(0.0, 1.7, 2.6); lamp.distance_fade_enabled = true; lamp.distance_fade_begin = 70.0; lamp.distance_fade_length = 30.0; lamp.light_specular = 0.1; lamp.visible = false; add_child(lamp); t.lamp = lamp
		var mark := Node3D.new(); mark.position = x * Vector3(0, 0.2, -0.4); add_child(mark); t.mark = mark
		for s: Array in [[Vector3(HW * 2.0 + 0.1, 2.4, FRONT - BACK), Vector3(0, 1.2, (FRONT + BACK) * 0.5)], [Vector3(4.4, 1.0, PORCH + 0.1 - BACK), Vector3(0, -0.5, (PORCH + BACK) * 0.5)]]:
			var q := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = s[0]; q.shape = bs; q.transform = x * Transform3D(Basis(), s[1]); _body.add_child(q)
		for z: float in [-1.0, 1.7]: var o := x * Vector3(0, 0, z); world.add_obstacle(Vector3(o.x, o.z, 2.2)); if z < 0.0: blocks.append(Vector3(o.x, o.z, 1.7)); var o2 := x * Vector3(0, 0, 0.9); blocks.append(Vector3(o2.x, o2.z, 1.6))
		tents.append(t); door(tents.size() - 1, true)
func _roof(x: float) -> float: return lerpf(RIDGE, WALL, clampf(absf(x) / HW, 0.0, 1.0))
func _tent() -> Dictionary:
	var out_ := {}; var mid := func(u: float, v: float) -> float: return sin(u * PI) * sin(v * PI)
	_new()
	for s: float in [-1.0, 1.0]:                                # the flysheet, tight at the ridge and slack between the poles
		_sheet(func(u: float, v: float) -> Vector3: var z := lerpf(BACK - 0.28, PORCH + 0.12, u if s > 0.0 else 1.0 - u); var bays := absf(sin((z - BACK) / 1.92 * PI)); return Vector3(s * v * (HW + 0.52), lerpf(RIDGE + 0.13, WALL + 0.02, v) - sin(v * PI) * (0.05 + 0.045 * bays) - bays * v * 0.035, z), 18, 7, GREEN, 0.0, 0.42, mid)
		_sheet(func(u: float, v: float) -> Vector3: var z := lerpf(BACK - 0.28, PORCH + 0.12, u if s > 0.0 else 1.0 - u); var bays := absf(sin((z - BACK) / 1.92 * PI)); return Vector3(s * (HW + 0.52 + v * 0.02), WALL + 0.02 - bays * 0.035 - v * (0.13 + 0.05 * absf(sin(z * 7.0))), z), 48, 1, TRIM, 0.0, 0.1, func(_u: float, v: float) -> float: return v * 0.5)
		_sheet(func(u: float, v: float) -> Vector3: return Vector3(s * (HW - sin(v * PI) * sin(u * PI) * 0.05), (1.0 - v) * WALL, lerpf(BACK, FRONT, u if s > 0.0 else 1.0 - u)), 12, 6, SAND, 0.0, 1.0, mid)      # the wall below it
		_sheet(func(u: float, v: float) -> Vector3: return Vector3(s * v * HW, lerpf(RIDGE, WALL, v) - sin(v * PI) * 0.06, lerpf(BACK, FRONT, u if s > 0.0 else 1.0 - u)), 6, 4, SAND, 0.0, 1.2)      # the lining under the roof
		for z: float in [-1.35, 0.75]:                            # windows of dark net under a rolled flap
			_sheet(func(u: float, v: float) -> Vector3: return Vector3(s * (HW + 0.012), lerpf(1.32, 0.78, v), z + (u - 0.5) * 0.85 * s), 2, 2, Color(0.20, 0.18, 0.13), 0.0, 2.2); _stick(Vector3(s * (HW + 0.05), 1.36, z - 0.47), Vector3(s * (HW + 0.05), 1.36, z + 0.47), 0.045, SAND, 0.0)
	_sheet(func(u: float, v: float) -> Vector3: var x := lerpf(HW, -HW, u); return Vector3(x, _roof(x) * (1.0 - v), BACK), 12, 6, SAND, 0.0, 1.0, mid)      # back
	for s: float in [-1.0, 1.0]: _sheet(func(u: float, v: float) -> Vector3: var x := lerpf(0.56, HW, u if s < 0.0 else 1.0 - u) * s; return Vector3(x, _roof(x) * (1.0 - v), FRONT), 5, 6, SAND, 0.0, 1.0, mid)      # front, beside the door
	_sheet(func(u: float, v: float) -> Vector3: var x := lerpf(-0.56, 0.56, u); return Vector3(x, lerpf(_roof(x), 1.95, v), FRONT), 4, 2, SAND, 0.0, 1.0)
	for x: float in [-HW - 0.40, HW + 0.40]:                     # poles of the porch, and the ridge pole
		_stick(Vector3(x, 0, PORCH - 0.1), Vector3(x, WALL + 0.10, PORCH - 0.1), 0.038, TEAK); _stick(Vector3(x, WALL + 0.08, PORCH - 0.1), Vector3(0, RIDGE + 0.09, PORCH - 0.1), 0.028, TEAK)
	_stick(Vector3(0, RIDGE + 0.07, BACK - 0.4), Vector3(0, RIDGE + 0.07, PORCH + 0.25), 0.036, TEAK)
	var z := BACK - 0.35
	while z < PORCH + 0.05: var tone := _r.randf_range(0.82, 1.12); _box_(Vector3(0, -0.02, z), Vector3(4.4, 0.04, 0.138), Color(TEAK.r * tone, TEAK.g * tone, TEAK.b * tone)); z += 0.145      # the deck
	for q: Array in [[Vector3(0, -0.14, PORCH + 0.05), Vector3(4.4, 0.2, 0.05)], [Vector3(-2.17, -0.14, 0.55), Vector3(0.05, 0.2, 6.0)], [Vector3(2.17, -0.14, 0.55), Vector3(0.05, 0.2, 6.0)], [Vector3(0, -0.14, BACK - 0.4), Vector3(4.4, 0.2, 0.05)]]: _box_(q[0], q[1], TEAK.darkened(0.25))
	for x: float in [-2.05, 0.0, 2.05]: for w: float in [BACK - 0.2, 0.6, PORCH - 0.1]: _stick(Vector3(x, -0.05, w), Vector3(x, -1.6, w), 0.07, TEAK.darkened(0.35))
	_box_(Vector3(0, 0.006, 2.6), Vector3(1.0, 0.012, 0.6), Color(0.42, 0.23, 0.17), 0.0); _lantern(Vector3(HW + 0.05, 0.0, 2.35)); _box_(Vector3(-1.35, 0.05, 2.55), Vector3(0.11, 0.09, 0.28), Color(0.25, 0.16, 0.10), 2.0); _box_(Vector3(-1.18, 0.05, 2.52), Vector3(0.11, 0.09, 0.28), Color(0.25, 0.16, 0.10), 2.0, Basis(Vector3.UP, 0.3))      # a mat, a lantern, somebody's boots
	out_.body = _take()
	_new(); for s: float in [-1.0, 1.0]: _stick(Vector3(s * 0.60, 0.04, FRONT + 0.05), Vector3(s * 0.60, 1.93, FRONT + 0.05), 0.06, SAND.darkened(0.06), 0.0, 9, 0.045); for y: float in [0.5, 1.0, 1.5]: _stick(Vector3(s * 0.60, y, FRONT + 0.05), Vector3(s * 0.60, y + 0.03, FRONT + 0.05), 0.068, TRIM, 0.0, 9)
	out_.open = _take()
	_new(); _sheet(func(u: float, v: float) -> Vector3: return Vector3(lerpf(-0.57, 0.57, u), lerpf(1.96, 0.0, v), FRONT + 0.012), 6, 8, SAND.lightened(0.05), 0.0, 1.15, mid); _box_(Vector3(0, 0.98, FRONT + 0.03), Vector3(0.022, 1.94, 0.006), TRIM, 0.0)
	out_.shut = _take()
	_new()
	for s: float in [-1.0, 1.0]: for w: float in [BACK - 0.2, 0.0, 1.7, PORCH]: _stick(Vector3(s * (HW + 0.5), WALL, w), Vector3(s * (HW + 1.75), -0.35, w * 1.12), 0.006, Color(0.85, 0.82, 0.72), 0.0, 4); _stick(Vector3(s * (HW + 1.72), -0.22, w * 1.12), Vector3(s * (HW + 1.85), -0.6, w * 1.12), 0.014, TEAK, 1.0, 5)
	out_.rope = _take()
	_new(); _box_(Vector3(0, 0.22, -1.25), Vector3(1.7, 0.36, 1.95), TEAK.darkened(0.2)); _box_(Vector3(0, 0.46, -1.25), Vector3(1.66, 0.17, 1.9), Color(0.90, 0.87, 0.80), 0.0); _box_(Vector3(0, 0.50, -0.85), Vector3(1.76, 0.14, 1.15), Color(0.44, 0.24, 0.18), 0.0)      # the bed
	for x: float in [-0.42, 0.42]: _box_(Vector3(x, 0.60, -1.95), Vector3(0.62, 0.15, 0.40), Color(0.95, 0.93, 0.88), 0.0, Basis(Vector3.RIGHT, 0.2))
	_lantern(Vector3(0, 1.9, -0.3)); _box_(Vector3(1.35, 0.22, 0.6), Vector3(0.45, 0.38, 0.68), Color(0.16, 0.24, 0.34), 2.0); _box_(Vector3(0, 0.008, 0.6), Vector3(1.5, 0.012, 1.4), Color(0.44, 0.34, 0.22), 0.0)
	out_["in"] = _take(); return out_
func _take() -> ArrayMesh: _st.index(); return _st.commit()
## Tied back by day, zipped up when somebody hides in it.
func door(i: int, open: bool) -> void: tents[i].open.visible = open; tents[i]["in"].visible = open; tents[i].shut.visible = not open
func door_at(i: int, z := 2.35) -> Vector2: var q: Vector3 = tents[i].x * Vector3(0, 0, z); return Vector2(q.x, q.z)
## How high somebody stands at this place: on the ground, on a deck, or on its step.
func floor_at(p: Vector2) -> float:
	var g := world.ground(p.x, p.y)
	for t in tents:
		if p.distance_to(t.at) > 6.0: continue
		var l: Vector3 = t.x.affine_inverse() * Vector3(p.x, t.x.origin.y, p.y); if absf(l.x) < 2.2 and l.z > BACK - 0.4 and l.z < PORCH + 0.45 + t.steps * 0.30: return lerpf(t.x.origin.y, g, clampf((l.z - PORCH - 0.05) / (0.40 + t.steps * 0.30), 0.0, 1.0))
	return g
## How far a place is from the outside of a tent.
func to_tent(i: int, p: Vector2) -> float:
	var l: Vector3 = tents[i].x.affine_inverse() * Vector3(p.x, tents[i].x.origin.y, p.y); return Vector2(maxf(absf(l.x) - 2.2, 0.0), maxf(maxf(BACK - 0.4 - l.z, l.z - PORCH - 0.1), 0.0)).length()
func hides(a: Vector2, b: Vector2) -> bool:
	for o in blocks: if Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.y), a, b).distance_to(Vector2(o.x, o.y)) < o.z: return true
	return false

# ---------------------------------------------------------------- the fire and what stands round it
func _card(rows: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows: for k: Vector2 in [Vector2(0, i), Vector2(1, i), Vector2(1, i + 1), Vector2(0, i), Vector2(1, i + 1), Vector2(0, i + 1)]: st.set_uv(Vector2(k.x, k.y / rows)); st.add_vertex(Vector3(k.x - 0.5, k.y / rows, 0))
	return st.commit()
func _fire() -> void:
	_new(); for k in 13: var a := TAU * k / 13.0; var s := _r.randf_range(0.10, 0.15); var tone := _r.randf_range(0.30, 0.44); _turned(Vector3(cos(a) * 0.62, -0.05, sin(a) * 0.62), [Vector2(s * 0.9, 0), Vector2(s * 1.15, s * 0.7), Vector2(s * 0.8, s * 1.3), Vector2(0, s * 1.5)], Color(tone, tone * 0.93, tone * 0.85), 1.0, 7)
	for k in 6: var a := TAU * k / 6.0 + 0.3; _stick(Vector3(cos(a) * 0.52, 0.04, sin(a) * 0.52), Vector3(cos(a) * 0.05, 0.30 + 0.05 * (k % 2), sin(a) * 0.05), 0.045, Color(0.17, 0.12, 0.09), 1.0, 7, 0.035)
	_done(90.0, Transform3D(Basis(), v3(C))); world.add_obstacle(Vector3(C.x, C.y, 0.8))
	_new(); for k in 9: _stick(Vector3(-0.35, 0.06 + 0.11 * (k / 4), (k % 4) * 0.12), Vector3(0.35, 0.06 + 0.11 * (k / 4), (k % 4) * 0.12 + 0.02), 0.055, Color(0.40, 0.29, 0.20))
	_done(70.0, Transform3D(Basis(Vector3.UP, 0.6), v3(on(2.4, -4.2))))
	_flame = MeshInstance3D.new(); _flame.mesh = _card(1); var fm := ShaderMaterial.new(); fm.shader = load("res://village/flame.gdshader"); _flame.material_override = fm; _flame.transform = Transform3D(Basis.from_scale(Vector3(0.85, 1.05, 1)), v3(C, 0.08)); _flame.visibility_range_end = 420.0; _flame.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2)); add_child(_flame)
	_smoke = MeshInstance3D.new(); _smoke.mesh = _card(7); var sm := ShaderMaterial.new(); sm.shader = load("res://village/smoke.gdshader"); _smoke.material_override = sm; _smoke.transform = Transform3D(Basis.from_scale(Vector3(1, 7.0, 1)), v3(C, 0.4)); _smoke.visibility_range_end = 650.0; _smoke.custom_aabb = AABB(Vector3(-6, 0, -6), Vector3(12, 2, 12)); add_child(_smoke)
	for m in [_flame, _smoke]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new(); _light.light_color = Color(1.0, 0.52, 0.19); _light.omni_range = 16.0; _light.position = v3(C, 1.0); _light.distance_fade_enabled = true; _light.distance_fade_begin = 130.0; _light.distance_fade_length = 60.0; _light.light_specular = 0.2; _light.visible = false; add_child(_light)
func _chair() -> ArrayMesh:
	_new(); var cloth := Color(0.36, 0.40, 0.28)      # it looks to -Z, like the people on it
	_sheet(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.50, 0.47 - sin(u * PI) * 0.035, (v - 0.5) * 0.46), 5, 2, cloth); _sheet(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.52, lerpf(0.96, 0.60, v), 0.33 - v * 0.05 + sin(u * PI) * 0.03), 5, 2, cloth)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.265; _stick(Vector3(x, 0.0, -0.22), Vector3(x, 0.66, -0.22), 0.014, TEAK, 1.0, 6); _stick(Vector3(x, 0.0, 0.24), Vector3(x, 0.98, 0.34), 0.014, TEAK, 1.0, 6); _box_(Vector3(x, 0.67, 0.03), Vector3(0.05, 0.02, 0.52), TEAK); _stick(Vector3(x, 0.47, -0.23), Vector3(x, 0.47, 0.27), 0.013, TEAK, 1.0, 6)
		for z: float in [-0.20, 0.22]: _stick(Vector3(-s * 0.25, 0.03, z), Vector3(s * 0.25, 0.45, z), 0.011, TEAK, 1.0, 6)
	return _take()
func _chairs() -> void:
	var m := _chair(); var spots := []
	for i in 6: var a := deg_to_rad(50.0 + 52.0 * i); var at := on(sin(a) * 2.75, cos(a) * 2.75); spots.append([at, C - at])
	for i in 4: var at := table_at + Vector2(-out.y, out.x) * (-0.5 + (i % 2)) * 1.0 + out * (0.78 if i > 1 else -0.78); spots.append([at, out * (-1.0 if i > 1 else 1.0)])
	for s: Array in spots:
		var d: Vector2 = s[1]; var yaw := atan2(-d.x, -d.y); var n := MeshInstance3D.new(); n.mesh = m; n.material_override = _mat; n.visibility_range_end = 90.0; add_child(n); chairs.append({at = s[0], yaw = yaw, n = n, fell = 0.0, to = 0.0, up = Basis(Quaternion(Vector3.UP, world.normal(s[0].x, s[0].y).slerp(Vector3.UP, 0.4)))})
	stand_up()
## Somebody jumped up: the chair goes over backwards.
func topple(i: int) -> void: chairs[i].to = 1.0
func stand_up() -> void: for c in chairs: c.fell = 0.0; c.to = 0.0; _lean(c)
func _lean(c: Dictionary) -> void: var b: Basis = c.up * Basis(Vector3.UP, c.yaw); c.n.transform = Transform3D(b * Basis(Vector3.RIGHT, c.fell * 1.62), v3(c.at) + b * Vector3(0, 0.03 * c.fell, 0.24 * c.fell))
func _awning() -> void:
	var x := Transform3D(Basis(Vector3.UP, yaw_to(out)), v3(table_at)); var poles := [Vector2(-2.1, -1.9), Vector2(2.1, -1.9), Vector2(2.1, 1.9), Vector2(-2.1, 1.9)]; _new()
	_sheet(func(u: float, v: float) -> Vector3: var a := (u - 0.5) * 2.0; var b := (v - 0.5) * 2.0; var e := maxf(absf(a), absf(b)); return Vector3(a * 2.35, lerpf(3.05, 2.22, pow(e, 0.85)) - sin(a * PI) * sin(a * PI) * 0.03 - (1.0 - absf(a * b)) * e * 0.10, -b * 2.15), 14, 14, SAND, 0.0, 0.0, func(u: float, v: float) -> float: return sin(u * PI) * sin(v * PI))
	for i in 4: var p: Vector2 = poles[i]; var g := world.ground((x * Vector3(p.x, 0, p.y)).x, (x * Vector3(p.x, 0, p.y)).z) - x.origin.y; _stick(Vector3(p.x, g - 0.1, p.y), Vector3(p.x, 2.32, p.y), 0.032, TEAK); _stick(Vector3(p.x, 2.25, p.y), Vector3(p.x * 1.75, g - 0.05, p.y * 1.6), 0.006, Color(0.85, 0.82, 0.72), 0.0, 4); var q := x * Vector3(p.x, 0, p.y); world.add_obstacle(Vector3(q.x, q.z, 0.12))
	_done(320.0, x); _new(); _box_(Vector3(0, 0.73, 0), Vector3(2.0, 0.035, 0.86), TEAK); _sheet(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.2, 0.754, (0.5 - v) * 0.86), 2, 2, Color(0.86, 0.80, 0.68))
	for s: float in [-0.9, 0.9]: for z: float in [-0.36, 0.36]: _stick(Vector3(s, -0.05, z), Vector3(s, 0.72, z), 0.026, TEAK)
	for k in 4: var c := Vector3(-0.5 + (k % 2), 0.76, 0.24 if k > 1 else -0.24); _turned(c, [Vector2(0, 0.004), Vector2(0.09, 0.004), Vector2(0.13, 0.018)], Color(0.88, 0.89, 0.86), 2.0, 14); _turned(c + Vector3(0.21, 0, 0.02), [Vector2(0.0, 0), Vector2(0.04, 0), Vector2(0.042, 0.085), Vector2(0.036, 0.085), Vector2(0.034, 0.01)], [Color(0.75, 0.22, 0.16), Color(0.20, 0.35, 0.45)][k % 2])
	_turned(Vector3(0.0, 0.76, 0.03), [Vector2(0.036, 0), Vector2(0.038, 0.17), Vector2(0.014, 0.23), Vector2(0.014, 0.29), Vector2(0, 0.29)], Color(0.10, 0.22, 0.12)); _turned(Vector3(-0.78, 0.76, 0.1), [Vector2(0.07, 0), Vector2(0.085, 0.10), Vector2(0.06, 0.17), Vector2(0.0, 0.19)], Color(0.55, 0.56, 0.56)); _lantern(Vector3(0.80, 0.76, -0.05))
	_lamps.append(_done(90.0, x)); world.add_obstacle(Vector3(table_at.x, table_at.y, 0.9)); _solid(x * Transform3D(Basis(), Vector3(0, 0.37, 0)), Vector3(2.0, 0.74, 0.86))
func _solid(x: Transform3D, s: Vector3) -> void: var q := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; q.shape = b; q.transform = x; _body.add_child(q)
func _kitchen() -> void:
	var x := Transform3D(Basis(Vector3.UP, yaw_to(-out)), v3(grill_at)); _new()                # a grill made of half a drum
	_sheet(func(u: float, v: float) -> Vector3: var a := PI * u; return Vector3((v - 0.5) * 0.95, 0.86 - sin(a) * 0.27, -cos(a) * 0.27), 10, 1, Color(0.16, 0.13, 0.12), 2.0); for s: float in [-1.0, 1.0]: _sheet(func(u: float, v: float) -> Vector3: var a := PI * u; return Vector3(s * 0.475, 0.86 - sin(a) * 0.27 * v, -cos(a) * 0.27 * v), 10, 1, Color(0.15, 0.12, 0.11), 2.0)
	for s: float in [-0.4, 0.4]: for z: float in [-0.2, 0.2]: _stick(Vector3(s, -0.05, z * 1.2), Vector3(s, 0.72, z), 0.015, IRON, 2.0, 6)
	_sheet(func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.9, 0.79, (0.5 - v) * 0.46), 1, 1, Color(0.95, 0.22, 0.05), 3.0); for k in 13: _stick(Vector3(-0.45 + k * 0.075, 0.868, -0.27), Vector3(-0.45 + k * 0.075, 0.868, 0.27), 0.005, Color(0.30, 0.30, 0.31), 2.0, 4)
	for k in 7: _stick(Vector3(-0.34 + k * 0.10, 0.89, -0.10 + 0.02 * (k % 2)), Vector3(-0.31 + k * 0.10, 0.89, 0.06 + 0.02 * (k % 3)), 0.017, Color(0.42, 0.17, 0.09), 2.0, 7)
	_lamps.append(_done(90.0, x)); world.add_obstacle(Vector3(grill_at.x, grill_at.y, 0.6)); _solid(x * Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.95, 0.9, 0.5))
	var q := on(12.0, 4.4); var y := Transform3D(Basis(Vector3.UP, yaw_to(C - q)), v3(q)); _new(); _box_(Vector3(0, 0.78, 0), Vector3(1.5, 0.04, 0.6), TEAK); for s: float in [-0.68, 0.68]: for z: float in [-0.25, 0.25]: _stick(Vector3(s, -0.1, z), Vector3(s, 0.77, z), 0.022, TEAK)
	for k in 3: _turned(Vector3(-0.5 + k * 0.42, 0.80, 0.02 * k), [Vector2(0.0, 0), Vector2(0.12 - k * 0.02, 0), Vector2(0.125 - k * 0.02, 0.15 - k * 0.02), Vector2(0.115 - k * 0.02, 0.15 - k * 0.02), Vector2(0.11 - k * 0.02, 0.02)], [Color(0.25, 0.25, 0.26), Color(0.18, 0.32, 0.42), Color(0.62, 0.62, 0.60)][k])
	for k in 3: _turned(Vector3(0.45 + k * 0.09, 0.80, 0.12 - 0.1 * k), [Vector2(0.03, 0), Vector2(0.03, 0.14), Vector2(0.012, 0.19), Vector2(0, 0.2)], [Color(0.62, 0.12, 0.08), Color(0.85, 0.65, 0.15), Color(0.3, 0.18, 0.08)][k])
	_lantern(Vector3(0.62, 0.80, -0.16)); for k in 2: _box_(Vector3(-0.35 + k * 0.62, 0.18, 0), Vector3(0.5, 0.34, 0.42), Color(0.50, 0.42, 0.30).darkened(0.1 * k)); _lamps.append(_done(90.0, y)); world.add_obstacle(Vector3(q.x, q.y, 0.8)); _solid(y * Transform3D(Basis(), Vector3(0, 0.4, 0)), Vector3(1.5, 0.8, 0.6))
	_new(); _box_(Vector3(0, 0.17, 0), Vector3(0.62, 0.34, 0.38), Color(0.12, 0.33, 0.52), 2.0); _box_(Vector3(0, 0.375, 0), Vector3(0.65, 0.07, 0.41), Color(0.90, 0.90, 0.88), 2.0); for s: float in [-1.0, 1.0]: _box_(Vector3(s * 0.33, 0.27, 0), Vector3(0.03, 0.05, 0.2), Color(0.90, 0.90, 0.88), 2.0)
	_box = _done(110.0); _new()                                                                       # what falls out of it
	for k in 9: var a := _r.randf() * TAU; var d := _r.randf_range(0.35, 1.0); var c := Vector3(cos(a) * d * 0.7 + 0.55, 0.02, sin(a) * d); if k < 5: _stick(c, c + Vector3(0.13, 0.0, _r.randf_range(-0.06, 0.06)), 0.018, Color(0.55, 0.24, 0.16), 2.0, 7)
	for k in 5: var a := _r.randf() * TAU; var c := Vector3(0.7 + cos(a) * 0.45, 0.033, sin(a) * 0.7); _stick(c, c + Vector3(cos(a * 2.0), 0, sin(a * 2.0)) * 0.115, 0.032, [Color(0.75, 0.12, 0.10), Color(0.82, 0.80, 0.76), Color(0.12, 0.42, 0.25)][k % 3], 2.0, 9)
	_spill = _done(50.0, Transform3D(Basis(Vector3.UP, yaw_to(out)), v3(box_at, 0.012))); tidy()
func tip() -> void: _box.visible = true; _box.transform = Transform3D(Basis(Vector3.UP, yaw_to(out)) * Basis(Vector3.BACK, -PI / 2.0), v3(box_at, 0.32)); _spill.visible = true
func put_away(on: bool) -> void: _box.visible = not on      # in the car, where he does not get at it
func tidy() -> void: _box.visible = true; _box.transform = Transform3D(Basis(Vector3.UP, yaw_to(out) + 0.3), v3(box_at)); _spill.visible = false
func _washing() -> void:
	var a := v3(on(14.8, 1.6)); var b := v3(on(15.4, 6.6)); _new(); var top := Vector3.UP * 1.95; for q: Vector3 in [a, b]: _stick(q - a - Vector3.UP * 0.2, q - a + top, 0.032, TEAK, 1.0, 7, 0.026); world.add_obstacle(Vector3(q.x, q.z, 0.15))
	var d := b - a; var line := func(t: float) -> Vector3: return d * t + top - Vector3.UP * sin(t * PI) * 0.12
	for k in 8: _stick(line.call(k / 8.0), line.call((k + 1) / 8.0), 0.005, Color(0.85, 0.82, 0.72), 0.0, 4)
	var f := d.normalized(); var hang := func(t: float, x0: float, x1: float, long: float, col: Color, taper := 1.0) -> void: _sheet(func(u: float, v: float) -> Vector3: return line.call(t) + f * lerpf(x0, x1, u) * lerpf(1.0, taper, v) - Vector3.UP * long * v, 4, 6, col, 0.0, 0.0, func(_u: float, v: float) -> float: return v * 3.0)
	hang.call(0.16, -0.24, -0.015, 0.92, Color(0.52, 0.46, 0.34), 0.9); hang.call(0.16, 0.015, 0.24, 0.92, Color(0.52, 0.46, 0.34), 0.9); hang.call(0.16, -0.24, 0.24, 0.26, Color(0.50, 0.44, 0.33))      # Dave's trousers
	hang.call(0.37, -0.28, 0.28, 0.66, Color(0.66, 0.31, 0.25)); for s: float in [-1.0, 1.0]: hang.call(0.37 + s * 0.055, -0.09, 0.09, 0.27, Color(0.66, 0.31, 0.25))
	hang.call(0.60, -0.33, 0.33, 1.05, Color(0.90, 0.88, 0.80)); hang.call(0.80, -0.26, 0.26, 0.62, Color(0.30, 0.45, 0.55)); _done(110.0, Transform3D(Basis(), a))

# ---------------------------------------------------------------- light and movement
func shake(i: int, much := 1.0) -> void: tents[i].shake = maxf(tents[i].shake, much)
## `lit`: how bright each tent should be; `fed`: somebody looks after the fire.
func step(dt: float, hour: float, lit: Array, fed: bool) -> void:
	var night := 1.0 - smoothstep(0.15, 0.75, Savanna.daylight); var f := (maxf(night, smoothstep(5.4, 6.4, hour) * (1.0 - smoothstep(9.0, 10.0, hour)) * 0.55) * (1.0 if hour > 12.0 and hour < 23.3 or hour > 5.0 else 0.6)) * (1.0 if fed else 0.35) * (1.0 - 0.85 * smoothstep(0.1, 0.6, Weather.rain)); _much = move_toward(_much, f, dt * 0.4)
	_flame.visible = _much > 0.03; _flame.material_override.set_shader_parameter("amount", _much); _light.visible = _much > 0.03 and Savanna.daylight < 0.85; var s := Time.get_ticks_msec() * 0.001; _light.light_energy = _much * 7.0 * (0.86 + 0.09 * sin(s * 9.1) + 0.07 * sin(s * 15.7 + 1.0) + 0.05 * sin(s * 31.0))
	var sm := clampf(maxf(_much, 0.22) * lerpf(0.35, 0.8, Savanna.daylight), 0.0, 1.0); _smoke.material_override.set_shader_parameter("amount", sm)
	var on_ := night if fed else 0.0; for l in _lamps: l.set_instance_shader_parameter("lit", on_)
	for i in tents.size():
		var t := tents[i]; t.lit = move_toward(t.lit, lit[i] * night, dt * 1.6); t.shake = maxf(t.shake - dt * 0.9, 0.0); var q: float = minf(t.shake, 1.0); for k: String in ["body", "shut", "open", "in", "rope"]: t[k].set_instance_shader_parameter("lit", t.lit); if k != "in": t[k].set_instance_shader_parameter("shake", q * q)
		t.lamp.visible = t.lit > 0.03; t.lamp.light_energy = t.lit * 1.1
	for c in chairs: if c.fell != c.to: c.fell = move_toward(c.fell, c.to, dt * 2.8); _lean(c)
