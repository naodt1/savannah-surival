class_name City
extends Node3D
## What stands where the park ends: fence, bypass and houses in the north, the railway bridge across the plain, the skyline behind it all and the land around the horizon.
var world: Savanna; var day: Daytime; var lion: Lion
var fence: PackedVector2Array          # x, z along the park fence
var gates: Array[Vector3]              # x, z, heading of the gates in it
var rail: PackedVector2Array           # the railway across the park
var half := Savanna.SIZE * 0.5         # how far the land reaches from the middle
var centre := Vector2(120, -1900)      # the middle of the towers
var close_ends := true                 # leads both ends of the fence on to the edge of the land, so that nobody walks around it
var rise := 26.0                       # how much higher the town lies than the edge of the land
var base := 0.0                        # height of the land beyond the edge
var built := false
var mats := {}
var barrier: Fence; var edge: CityEdge; var bridge: Viaduct
func _breathe() -> void: await world._breathe()
func mat(file: String, key := "", set := {}) -> ShaderMaterial:
	if key == "": key = file
	if not mats.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://city/%s.gdshader" % file); mats[key] = m
		for k in set: m.set_shader_parameter(k, set[k])
	return mats[key]
## Height of the ground anywhere, also beyond the end of the land, where it runs out to a level plain.
func land(x: float, z: float) -> float:
	var out := maxf(absf(x), absf(z)) - half; if out <= 0.0: return world.ground(x, z)
	return lerpf(world.ground(clampf(x, -half, half), clampf(z, -half, half)), base, smoothstep(0.0, 520.0, out)) + climb(x, z)
## The town lies a little higher than the park, as it really does, so that it looks over the swells of the plain.
func climb(x: float, z: float) -> float: return rise * smoothstep(-half - 60.0, -half - 720.0, z) * smoothstep(3200.0, 1700.0, absf(x - centre.x))
func build() -> void:
	var sum := 0.0; for i in 40: sum += world.ground(lerpf(-half, half, i / 39.0), -half)
	base = sum / 40.0
	barrier = Fence.new(); barrier.city = self; edge = CityEdge.new(); edge.city = self; bridge = Viaduct.new(); bridge.city = self
	barrier.trace(); bridge.trace()
	for n: Node3D in [barrier, edge, bridge]: add_child(n)
	for f: Callable in [_horizon, _towers, barrier.build, edge.build, bridge.build]: await f.call()
	_look(); built = true
## A mesh or many of one, never casting shadows unless asked, gone beyond `far`.
func one(m: Mesh, material: Material, far := 0.0, near := 0.0, shade := false, parent: Node = self) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = material; _range(i, far, near, shade); parent.add_child(i); return i
func many(m: Mesh, x: Array, material: Material, far := 0.0, near := 0.0, shade := false, parent: Node = self, cols: Array = [], extra: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = not cols.is_empty(); mm.use_custom_data = not extra.is_empty(); mm.mesh = m; mm.instance_count = x.size()
	for i in x.size():
		mm.set_instance_transform(i, x[i])
		if mm.use_colors: mm.set_instance_color(i, cols[i])
		if mm.use_custom_data: mm.set_instance_custom_data(i, extra[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = material; _range(n, far, near, shade); parent.add_child(n); return n
func _range(i: GeometryInstance3D, far: float, near: float, shade: bool) -> void:
	i.visibility_range_end = far; i.visibility_range_begin = near
	if not shade: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const EVERYWHERE := AABB(Vector3(-6000, -500, -6000), Vector3(12000, 3000, 12000))      # the shader draws these within reach, so they are never culled for being too far

# ---------------------------------------------------------------- the horizon
## The land goes on past its end: first the same ground as in the park, then a wide plain that rises to the hills.
func _horizon() -> void:
	var patch: Variant = world.get("_patch"); var ring := func(rs: Array, step: float, height: Callable, tint: Callable) -> ArrayMesh:
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var k := int(8.0 * half / step); var e := k + 1
		for j in rs.size():
			for i in e:
				var t := fposmod(i / float(k), 1.0) * 4.0; var side := int(t) % 4; var a := (t - floorf(t)) * 2.0 - 1.0; var p: Vector2 = [Vector2(a, -1), Vector2(1, a), Vector2(-a, 1), Vector2(-1, -a)][side]; var out: float = rs[j]
				var q := p * half + (p.normalized() * p.length() if out < 2000.0 else p.normalized() * 1.2) * out; v.append(Vector3(q.x, height.call(q, out), q.y)); c.append(tint.call(q, out))
			await _breathe()
		nn.resize(v.size())
		for j in rs.size():
			for i in e:
				var o := j * e + i; var a := v[j * e + (i + 1) % k] - v[j * e + (i + k - 1) % k]; var b := v[mini(j + 1, rs.size() - 1) * e + i] - v[maxi(j - 1, 0) * e + i]; var u := a.cross(b).normalized(); nn[o] = u if u.y > 0.0 else -u
				if j < rs.size() - 1 and i < k: ix.append_array([o, o + e, o + 1, o + 1, o + e, o + e + 1])
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
	var m: ArrayMesh = await ring.call([-1.5, 10.0, 30.0, 70.0, 140.0, 260.0, 420.0, 640.0, 900.0], 15.0, func(q: Vector2, out: float) -> float: return land(q.x, q.y) - (0.35 if out < 0.0 else 0.0), func(q: Vector2, _o: float) -> Color: return Color((patch.get_noise_2d(q.x, q.y) * 0.5 + 0.5) if patch else 0.5, 0, 0, 0))
	var own := world._shader("ground").duplicate() as ShaderMaterial; own.set_shader_parameter("sheet", false); one(m, own)
	var tone := func(q: Vector2, out: float) -> Color:
		var town := smoothstep(1500.0, 500.0, q.distance_to(centre)) * smoothstep(3500.0, 1800.0, out); var c := Color(0.36, 0.27, 0.14).lerp(Color(0.24, 0.215, 0.11), 0.5 + 0.5 * sin(q.x * 0.0021 + q.y * 0.0013)).lerp(Color(0.21, 0.20, 0.16), town).lerp(Color(0.12, 0.15, 0.09), smoothstep(2200.0, 4200.0, out)); return Color(c.r, c.g, c.b, 0.03)
	m = await ring.call([560.0, 800.0, 1100.0, 1500.0, 2100.0, 2700.0, 3300.0, 3900.0, 4400.0, 4900.0, 5400.0], 18.0, func(q: Vector2, out: float) -> float: return base - 3.0 * smoothstep(900.0, 560.0, out) - 1.0 + _hills(q, out) + climb(q.x, q.y), tone)
	var far := one(m, mat("far")); far.custom_aabb = EVERYWHERE; await _breathe()
## Four soft knuckles in the west-south-west, one lone hill far in the east, high land behind the city; everywhere else only a breath of a rise.
func _hills(q: Vector2, out: float) -> float:
	var az := rad_to_deg(atan2(q.x, -q.y)); var up := 0.0; var rise := smoothstep(2100.0, 4900.0, out); var bump := func(at: float, wide: float) -> float: var d := absf(wrapf(az - at, -180.0, 180.0)) / wide; return exp(-d * d)
	var ridge := 168.0 * smoothstep(-137.0, -124.0, az) * smoothstep(-92.0, -104.0, az)      # one long back
	for k in [[-124.5, 3.3, 52.0], [-117.6, 2.6, 96.0], [-111.4, 2.9, 122.0], [-104.6, 2.5, 74.0]]: up = maxf(up, bump.call(k[0], k[1]) * float(k[2])) 
	up += ridge + ridge * 0.05 * (sin(az * 2.3) + 0.7 * sin(az * 5.1 + 1.0))
	up += 78.0 * bump.call(66.0, 4.5) + 38.0 * bump.call(112.0, 9.0) + 70.0 * bump.call(-32.0, 24.0) + 46.0 * bump.call(18.0, 20.0)
	return (up + 14.0 + 7.0 * sin(az * 0.21) + 4.0 * sin(az * 0.83 + 1.0)) * rise * (1.0 + 0.05 * sin(az * 1.9 + out * 0.004))

# ---------------------------------------------------------------- the towers
func _towers() -> void:
	var sky := Skyline.new(); sky.ground = land; sky.towers(centre, land(centre.x, centre.y) - 1.0); await _breathe()
	var t := one(sky.s.mesh(), mat("far", "far_town", {town = true})); t.custom_aabb = EVERYWHERE; await _breathe()
	var lots: Array = sky.low(centre, half, func(p: Vector2) -> bool: return bridge.away(p) > 24.0 and maxf(absf(p.x), absf(p.y)) > half + 30.0); await _breathe()
	var cube := Shapes.new(); var pl := Shapes.box2(1, 1); cube.prism(pl, 0, pl, 1, Shapes.wall(Color.WHITE, Shapes.GRID, 3.3, 3.2, 0), Shapes.wall(Color(0.62, 0.55, 0.50)))
	var ball := Shapes.new(); var leaf := Shapes.wall(Color.WHITE); ball.prism(Shapes.round2(0.42, 7), -0.36, Shapes.round2(0.52, 7), 0.05, leaf, null, true); ball.prism(Shapes.round2(0.52, 7), 0.05, Shapes.round2(0.30, 7), 0.42, leaf, leaf, true)
	for q in [[cube.mesh(), lots[0], {blocks = true, town = true}], [ball.mesh(), lots[1], {blocks = true, town = true}]]:
		var x := []; var c := []; for o in q[1]: x.append(o[0]); c.append(o[1])
		var n := many(q[0], x, mat("far", "far_blocks", q[2]), 0.0, 0.0, false, self, c); n.custom_aabb = EVERYWHERE; await _breathe()
	_glows(sky, lots[0])
## One mesh for the red lamps on the tops and the street lamps of the whole city.
var night_only: Array[GeometryInstance3D] = []
func _glows(sky: Skyline, houses: Array) -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 3
	var dot := func(p: Vector3, col: Color, size: float, blink: float) -> void:
		var o := v.size(); for k in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(p); uv.append(k); u2.append(Vector2(size, blink)); c.append(col)
		ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	for p in sky.tops: dot.call(p, Color(1.0, 0.07, 0.03) * 2.2, 5.0, r.randf_range(0.05, 1.0))
	for i in houses.size():
		if i % 2 == 0: var o: Vector3 = houses[i][0].origin; dot.call(Vector3(o.x + 14.0, o.y + 3.0 + r.randf_range(6, 10), o.z + 13.0), (Color(1.0, 0.55, 0.20) if r.randf() < 0.7 else Color(0.85, 0.92, 1.0)) * r.randf_range(0.5, 1.3), 5.5, 0.0)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var n := one(m, mat("lights")); n.custom_aabb = EVERYWHERE; night_only.append(n)

# ---------------------------------------------------------------- light, haze and lamps follow the day
var lamps := 0.0; var _next := 0.0; var shown := 0.0;
func _process(dt: float) -> void:
	_next -= dt; if _next > 0.0 or not built: return
	_next = 0.12; _look()
func _look() -> void:
	if day == null or day.env == null: return
	var cam := get_viewport().get_camera_3d(); var s := day.sun; var e := day.env; var h := day.hour; lamps = 1.0 - smoothstep(0.10, 0.62, Savanna.daylight)
	var awake := lerpf(0.36, 0.10, smoothstep(21.5, 25.5, h if h > 12.0 else h + 24.0)) if h > 12.0 or h < 4.5 else lerpf(0.10, 0.28, smoothstep(4.5, 6.2, h))
	var look := {light_dir = s.global_basis.z, light_col = Vector3(s.light_color.r, s.light_color.g, s.light_color.b) * s.light_energy, amb_col = Vector3(e.ambient_light_color.r, e.ambient_light_color.g, e.ambient_light_color.b) * e.ambient_light_energy, fog_col = Vector3(e.fog_light_color.r, e.fog_light_color.g, e.fog_light_color.b), lamps = lamps, awake = awake, expo = e.tonemap_exposure, reach = cam.far if cam else 3400.0}
	if day.sky: look.hazy = day.haze; for k in ["sun_dir", "day", "dusk", "grey", "storm", "dust"]: look[k] = day.sky.get_shader_parameter(k)
	shown = near(cam.global_position) if cam else 1.0; look.shown = shown; edge.visible = shown > 0.004
	for m: ShaderMaterial in mats.values(): for k in look: m.set_shader_parameter(k, look[k])
	for n in night_only: n.visible = lamps > 0.01
	if day.sky and cam: var d := Vector2(centre.x - cam.global_position.x, centre.y - cam.global_position.z); day.sky.set_shader_parameter("town", Vector4(d.x / d.length(), d.y / d.length(), 700.0 / d.length(), lamps * (1.0 - smoothstep(0.0, 0.5, Savanna.daylight) * 0.6) / e.tonemap_exposure * shown * shown))
## How much of the town he can see from here: nothing out in the park, all of it close to the fence.
func near(p: Vector3) -> float: return smoothstep(FAR, NEAR, Savanna.fence_dist(Vector2(p.x, p.z)))
const FAR := 360.0; const NEAR := 130.0
## 1 on the mown strip along the fence, 0 away from it: no grass or bush should grow there. Costs next to nothing far from the fence.
func mown(x: float, z: float) -> float: return barrier.mown(x, z) if barrier else 0.0
## Sends a train across now (tests, or a scene that wants one).
func send_train() -> void: bridge.send()
