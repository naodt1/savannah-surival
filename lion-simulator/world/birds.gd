class_name Birds
extends Node3D
## Guineafowl that burst out of the grass at your feet, and vultures that wheel over a kill.
var world: Savanna
var lions: Array[Lion] = []
var _flocks: Array[Dictionary] = []
var _air: Array[Dictionary] = []
var _vult: Array[Dictionary] = []
var _focus := Vector2(40, -60)
var _t := 0.0
var _snd: AudioStreamPlayer3D
func _ready() -> void:
	var gm: Mesh = load("res://world/guineafowl.res"); var r := RandomNumberGenerator.new(); r.seed = 8
	for i in 130:
		var p := Vector2(r.randf_range(-1200, 1200), r.randf_range(-1000, 1280)); if i < 7: p *= 0.12
		if p.length() < 16.0 or Savanna.pool_dist(p) < 15.0: p += Vector2(35, 35)
		_flocks.append({at = p, wait = 0.0})
	for i in 14: var n := MeshInstance3D.new(); n.mesh = gm; n.visible = false; n.extra_cull_margin = 1.0; add_child(n); n.set_instance_shader_parameter("beat", r.randf_range(0.0, 6.0)); _air.append({n = n, v = Vector3.ZERO, t = -1.0, f = 0})
	var vm := _vulture()
	for i in 7:
		var n := MeshInstance3D.new(); n.mesh = vm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _vult.append({n = n, a = r.randf() * TAU, r = r.randf_range(16.0, 46.0), h = r.randf_range(36.0, 62.0), c = _focus, w = r.randf_range(0.85, 1.15)})
	_snd = AudioStreamPlayer3D.new(); _snd.stream = load("res://audio/wings.wav"); _snd.unit_size = 9.0; add_child(_snd)
func flushing() -> int: return _air.reduce(func(n: int, b: Dictionary) -> int: return n + int(b.t >= 0.0), 0)
func _process(dt: float) -> void:
	_t += dt
	for i in _flocks.size():
		var f := _flocks[i]; f.wait -= dt
		if f.wait > 0.0: continue
		for l in lions:
			var p := Vector2(l.position.x, l.position.z)
			if p.distance_to(f.at) < (4.0 if l.rig.stalk > 0.5 else 7.5): _burst(f, i, p); break
	for b in _air:
		if b.t < 0.0: continue
		b.t += dt; var n: MeshInstance3D = b.n; var v: Vector3 = b.v; v.y = lerpf(v.y, 0.6 if b.t < 1.8 else -2.6, 1.0 - exp(-1.3 * dt)); b.v = v; n.position += v * dt; var g := world.ground(n.position.x, n.position.z)
		n.rotation = Vector3(clampf(v.y * 0.10, -0.3, 0.5), atan2(-v.x, -v.z), 0.0); n.set_instance_shader_parameter("flap", lerpf(1.0, 0.45, smoothstep(1.5, 2.6, b.t)))
		if n.position.y < g + 0.15 and b.t > 1.0 or b.t > 9.0: b.t = -1.0; n.visible = false; _flocks[b.f].at = Vector2(n.position.x, n.position.z).clamp(Vector2.ONE * -620.0, Vector2.ONE * 620.0)
	# vultures: over the freshest kill, otherwise drifting
	if Engine.get_process_frames() % 90 == 0:
		var kill := false
		for h: Herd in get_tree().get_nodes_in_group("herds"):
			if h.asleep: continue
			for m in h.members: if m.state == Prey.DEAD and m.dead_for > 4.0 and not m.stored: _focus = m.p2(); kill = true
		if not kill and randf() < 0.05: _focus = Vector2(lions[0].position.x, lions[0].position.z) + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 120.0)
	var day := Savanna.daylight > 0.25
	for b in _vult:
		b.c = (b.c as Vector2).lerp(_focus, 1.0 - exp(-0.10 * dt)); b.a += dt * 7.5 * b.w / b.r; var n: MeshInstance3D = b.n; n.visible = day; if not day: continue
		var c: Vector2 = b.c + Vector2.from_angle(b.a) * b.r; n.position = Vector3(c.x, b.h + sin(_t * 0.13 + b.r) * 4.0, c.y); n.rotation = Vector3(0, -float(b.a) - PI, 0) ; n.rotate_object_local(Vector3.BACK, -0.30 + sin(_t * 0.7 + b.r) * 0.06)
func _burst(f: Dictionary, i: int, from: Vector2) -> void:
	f.wait = 25.0; var k := 0; _snd.position = Vector3(f.at.x, world.ground(f.at.x, f.at.y) + 0.5, f.at.y); _snd.pitch_scale = randf_range(0.95, 1.15); _snd.play()
	for b in _air:
		if b.t >= 0.0: continue
		var n: MeshInstance3D = b.n; var p: Vector2 = f.at + Vector2.from_angle(randf() * TAU) * randf() * 1.8; n.position = Vector3(p.x, world.ground(p.x, p.y) + 0.25, p.y); n.visible = true
		var d: Vector2 = (f.at - from).normalized().rotated(randf_range(-0.9, 0.9)) * randf_range(7.0, 10.5); b.v = Vector3(d.x, randf_range(3.6, 5.6), d.y); b.t = randf_range(0.0, 0.2); b.f = i; k += 1
		if k >= 7: break
	for h: Herd in get_tree().get_nodes_in_group("herds"):                    # their clatter warns the grazers close by
		for m in h.members: if m.state == Prey.GRAZE and h.kind != "hyena" and not h is Giants and m.p2().distance_to(f.at) < 35.0: m.aware = maxf(m.aware, 0.45)
func _vulture() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var dark := Color(0.075, 0.055, 0.045); var pale := Color(0.36, 0.31, 0.25)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, k: Color) -> void: for v in [a, b, c]: st.set_color(k); st.set_normal(Vector3.UP); st.add_vertex(v)
	for i in 8:                                                               # body: a stretched drop
		var a := TAU * i / 8.0; var b := TAU * (i + 1) / 8.0; var ra := Vector3(cos(a) * 0.14, sin(a) * 0.13, 0); var rb := Vector3(cos(b) * 0.14, sin(b) * 0.13, 0)
		tri.call(Vector3(0, 0, -0.48), ra + Vector3(0, 0, -0.18), rb + Vector3(0, 0, -0.18), pale); tri.call(ra + Vector3(0, 0, -0.18), rb * 0.75 + Vector3(0, 0, 0.32), rb + Vector3(0, 0, -0.18), dark); tri.call(ra + Vector3(0, 0, -0.18), ra * 0.75 + Vector3(0, 0, 0.32), rb * 0.75 + Vector3(0, 0, 0.32), dark)
	tri.call(Vector3(-0.07, 0, 0.25), Vector3(0.07, 0, 0.25), Vector3(0.20, 0, 0.62), dark); tri.call(Vector3(-0.07, 0, 0.25), Vector3(0.20, 0, 0.62), Vector3(-0.20, 0, 0.62), dark)
	for s in [-1.0, 1.0]:
		var a := Vector3(s * 0.08, 0.05, -0.22); var b := Vector3(s * 0.72, 0.15, -0.34); var c := Vector3(s * 1.05, 0.19, -0.20); var d := Vector3(s * 0.95, 0.17, 0.16); var e := Vector3(s * 0.10, 0.04, 0.24); var q := Vector3(s * 0.60, 0.13, 0.26)
		tri.call(a, b, q, dark); tri.call(a, q, e, pale * 0.6); tri.call(b, c, d, dark); tri.call(b, d, q, dark)
		for k in 6: var t := k / 5.0; var o := c.lerp(d, t); var w := (d - c) * 0.075; tri.call(o - w, o + w, o + Vector3(s * lerpf(0.42, 0.20, t), 0.10, lerpf(-0.16, 0.30, t)), dark)
	var m := st.commit(); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 1.0; m.surface_set_material(0, mt); return m
