class_name Viaduct
extends Node3D
## The railway crosses the park high above the animals: a slender concrete bridge on single piers, and now and then a train.
const P = preload("res://city/shapes.gd")
const SPAN := 32.0
var city: City
var line := PackedVector2Array(); var run := PackedFloat32Array(); var high := PackedFloat32Array(); var length := 0.0; var piers := 0
## The line is carried on well past the land at both ends, so that it fades into the haze.
func trace() -> void:
	line = city.rail.duplicate()
	if line.size() < 2: return
	for i in 2: var d := (line[0] - line[1]).normalized(); line.insert(0, line[0] + d * 1250.0); line.reverse()
	run.append(0.0); for i in line.size() - 1: run.append(run[-1] + line[i].distance_to(line[i + 1]))
	length = run[-1]
func on(s: float) -> Vector2:
	var i := clampi(run.bsearch(s) - 1, 0, line.size() - 2); return line[i].lerp(line[i + 1], clampf((s - run[i]) / (run[i + 1] - run[i]), 0.0, 1.0))
## Metres from the railway.
func away(p: Vector2) -> float:
	var d := INF
	for i in line.size() - 1: d = minf(d, Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p))
	return d
func level(s: float) -> float: var t := clampf(s / SPAN, 0.0, high.size() - 1.001); return lerpf(high[int(t)], high[int(t) + 1], t - int(t))
func build() -> void:
	if line.size() < 2: return
	var n := int(length / SPAN); var g := PackedFloat32Array(); for i in n + 1: var p := on(i * SPAN); g.append(city.land(p.x, p.y))
	for i in n + 1:                            # nearly level: the wide mean of the land, 12 m up
		var h := 0.0; var w := 0.0
		for j in range(-14, 15): var a := exp(-j * j / 90.0); h += g[clampi(i + j, 0, n)] * a; w += a
		high.append(h / w + 12.0)
	for k in 5:                                # never lower than 8 m over the ground or higher than 18
		for i in n + 1: high[i] = clampf(high[i], g[i] + 8.0, maxf(g[i] + 18.0, high[i] - 1.0))
		var c := high.duplicate()
		for i in range(1, n): high[i] = (c[i - 1] + c[i] * 2.0 + c[i + 1]) * 0.25
	for i in n + 1: high[i] = maxf(high[i], g[i] + 8.0)
	await city._breathe()
	var grey := P.wall(Color(0.50, 0.485, 0.455), P.CONCRETE); var pale := P.wall(Color(0.55, 0.535, 0.50), P.CONCRETE); var dark := P.wall(Color(0.30, 0.29, 0.28), P.CONCRETE)
	var foot := func(w: float, d: float) -> PackedVector2Array: var c := d * 0.30; return PackedVector2Array([Vector2(-w + c, -d), Vector2(w - c, -d), Vector2(w, -d + c), Vector2(w, d - c), Vector2(w - c, d), Vector2(-w + c, d), Vector2(-w, d - c), Vector2(-w, -d + c)])
	var s := P.new(); s.prism(foot.call(2.05, 1.15), 0, foot.call(1.9, 1.05), 1.0, P.wall(Color(0.50, 0.485, 0.455), P.CONCRETE, 3.2, 3.3, 1)); var shaft := s.mesh()                     # a pier, stretched to its height; x is across the line
	s = P.new(); s.prism(foot.call(1.9, 1.05), -5.4, foot.call(3.1, 1.35), -3.6, grey); s.prism(foot.call(3.1, 1.35), -3.6, foot.call(3.1, 1.35), -2.75, grey, grey)      # its head, hung below the rails (y 0)
	for x in [-1.9, 1.9]: s.box(Vector3(x, -2.75, 0), Vector3(0.8, 0.3, 1.5), dark)
	_deck(s, pale, dark, true); var full := s.mesh()
	s = P.new(); s.prism(P.box2(3.8, 2.1), -5.4, P.box2(6.2, 2.7), -3.4, grey); s.box(Vector3(0, -3.4, 0), Vector3(6.2, 0.7, 2.7), grey); _deck(s, pale, dark, false); var plain := s.mesh()
	var town := city.mat("town"); var sb := StaticBody3D.new(); sb.collision_layer = 3; sb.collision_mask = 0; add_child(sb); var x := []; var y := []
	for i in n:
		var a := on(i * SPAN); var b := on((i + 1) * SPAN); var d := (b - a).normalized(); var a3 := Vector3(a.x, high[i], a.y); var b3 := Vector3(b.x, high[i + 1], b.y); var turn := Basis(Vector3.UP, atan2(-d.x, -d.y))
		x.append(Transform3D(Basis(turn.x, Vector3.UP, -(b3 - a3) / SPAN), a3)); y.append(Transform3D(turn * Basis.from_scale(Vector3(1, high[i] - 5.3 - g[i] + 1.0, 1)), Vector3(a.x, g[i] - 1.0, a.y)))
		if maxf(absf(a.x), absf(a.y)) < city.half + 4.0:
			var c := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = Vector3(4.0, high[i] - 3.0 - g[i] + 2.0, 2.2); c.shape = q; c.transform = Transform3D(turn, Vector3(a.x, (high[i] - 3.0 + g[i] - 2.0) * 0.5, a.y)); sb.add_child(c); piers += 1
			for k: float in [-1.0, 1.0]: var o := a + Vector2(turn.x.x, turn.x.z) * k; city.world.add_obstacle(Vector3(o.x, o.y, 1.6))
		if x.size() == 8 or i == n - 1:
			city.many(full, x, town, 420.0, 0.0, true, self); city.many(plain, x, town, 2300.0, 420.0, false, self); city.many(shaft, y, town, 2300.0, 0.0, true, self); x.clear(); y.clear(); await city._breathe()
	_make_train()
## One span between two piers, along -z: two girders with ribs, the deck, side walls with a glassy screen, walkway and rails.
func _deck(s: Shapes, pale: Array, dark: Array, near: bool) -> void:
	var l := SPAN; var mid := -l * 0.5
	for x in [-1.9, 1.9]: s.slab(Vector3(x, -2.5, mid), Vector3(0.55, 1.75, l - 0.25), pale); s.slab(Vector3(x, -2.55, mid), Vector3(1.0, 0.4, l - 0.25), pale)
	s.slab(Vector3(0, -0.85, mid), Vector3(7.4, 0.35, l - 0.08), pale, dark)
	for k in [-1.0, 1.0]:
		s.prism(PackedVector2Array([Vector2(k * 2.2, 0), Vector2(k * 3.7, 0), Vector2(k * 3.7, -l + 0.1), Vector2(k * 2.2, -l + 0.1)]), -0.86, PackedVector2Array([Vector2(k * 2.2, 0), Vector2(k * 3.7, 0), Vector2(k * 3.7, -l + 0.1), Vector2(k * 2.2, -l + 0.1)]), -0.5, pale, dark)
		s.slab(Vector3(k * 3.6, -0.7, mid), Vector3(0.22, 1.3, l - 0.06), pale); s.box(Vector3(k * 3.6, 0.6, mid), Vector3(0.08, 0.95, l), P.wall(Color(0.38, 0.43, 0.46), P.SHEET, 2.0, 3.0, 1))
		if near:
			for i in 16: s.box(Vector3(k * 3.68, -0.6, -1.0 - i * 2.0), Vector3(0.14, 2.2, 0.14), P.wall(Color(0.34, 0.36, 0.38)))
			for i in 4: s.slab(Vector3(k * 1.0, -2.3, -4.0 - i * 8.0), Vector3(1.7, 1.45, 0.3), pale)
			s.box(Vector3(k * 0.72, 0.0, mid), Vector3(0.08, 0.17, l), P.wall(Color(0.28, 0.22, 0.18)))

# ---------------------------------------------------------------- the train
const COACHES := 10; const LONG := 25.6
var train: Node3D; var _wagons: MultiMesh; var _engine: MeshInstance3D; var _at := 0.0; var _way := 1.0; var _speed := 25.0; var _wait := 90.0; var _sound: AudioStreamPlayer3D
var moving := false; var _front: MultiMeshInstance3D
func _shell(w: float, y0: float, y1: float) -> Array:      # half the outline from the floor over the roof
	return [Vector2(w, y0), Vector2(w, y1 - 0.9), Vector2(w * 0.90, y1 - 0.38), Vector2(w * 0.62, y1 - 0.08), Vector2(0, y1), Vector2(-w * 0.62, y1 - 0.08), Vector2(-w * 0.90, y1 - 0.38), Vector2(-w, y1 - 0.9), Vector2(-w, y0)]
func _body(s: Shapes, o: Array, z0: float, z1: float, side: Array, roof: Array, front := 1.0) -> void:
	var c := Vector2(0, 1.0)
	for i in o.size() - 1:
		var a: Vector2 = o[i]; var b: Vector2 = o[i + 1]; var n := Vector3((b - a).y, -(b - a).x, 0).normalized(); var a1 := c + (a - c) * front; var b1 := c + (b - c) * front; var w := side if i == 0 or i == o.size() - 2 else roof
		s.quad(Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1), Vector3(a1.x, a1.y, z0), Vector3(b1.x, b1.y, z0), [n, n, n, n], [Vector2(0, b.y), Vector2(0, a.y), Vector2(z1 - z0, a.y), Vector2(z1 - z0, b.y)], w)
	for e in [[z0, front, -1.0], [z1, 1.0, 1.0]]:
		for i in range(1, o.size() - 1):
			var p: Array = [o[0], o[i], o[i + 1]].map(func(q: Vector2) -> Vector3: var k: Vector2 = c + (q - c) * float(e[1]); return Vector3(k.x, k.y, e[0])); var nn := Vector3(0, 0, e[2])
			if e[2] > 0.0: s.quad(p[2], p[1], p[0], p[0], [nn, nn, nn, nn], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], side)
			else: s.quad(p[0], p[1], p[2], p[2], [nn, nn, nn, nn], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], side)
func _make_train() -> void:
	train = Node3D.new(); add_child(train); train.visible = false; var white := P.wall(Color(0.66, 0.66, 0.65)); var red := P.wall(Color(0.42, 0.045, 0.035)); var grey := P.wall(Color(0.22, 0.225, 0.235)); var roof := P.wall(Color(0.42, 0.43, 0.44)); var under := P.wall(Color(0.05, 0.05, 0.055)); var glass := P.wall(Color(0.05, 0.05, 0.055), P.CABIN, 1.75, 3.0, 0)
	var s := P.new(); _body(s, _shell(1.55, 1.05, 4.35), -12.6, 12.6, white, roof); s.box(Vector3(0, 0.55, 0), Vector3(2.7, 0.55, 17.0), under)
	for k in [-1.0, 1.0]:
		s.box(Vector3(k * 1.555, 2.15, 0), Vector3(0.03, 0.95, 20.6), glass); s.box(Vector3(k * 1.56, 1.35, 0), Vector3(0.03, 0.42, 25.1), red); s.box(Vector3(k * 1.56, 1.05, 0), Vector3(0.02, 0.28, 25.1), grey)
		for z in [-11.5, 11.5]: s.box(Vector3(k * 1.565, 1.12, z), Vector3(0.03, 2.05, 0.85), grey)
		for z in [-9.3, -6.9, 6.9, 9.3]: s.box(Vector3(k * 0.72, 0.17, z), Vector3(0.13, 0.86, 0.84), under)
	s.box(Vector3(0, 1.2, 12.75), Vector3(1.9, 2.7, 0.4), under); s.box(Vector3(0, 4.25, 4), Vector3(1.4, 0.22, 5), roof); var coach := s.mesh()
	s = P.new(); var o := _shell(1.6, 1.15, 4.55); _body(s, o, -8.2, 10.4, red, grey); _body(s, o, -10.8, -8.2, red, grey, 0.80); s.box(Vector3(0, 0.45, 0), Vector3(2.8, 0.75, 20.5), under)
	for k in [-1.0, 1.0]:
		s.box(Vector3(k * 1.61, 1.75, 0.4), Vector3(0.03, 0.55, 19.8), white); s.box(Vector3(k * 1.605, 2.7, -7.2), Vector3(0.03, 0.85, 1.3), glass); s.box(Vector3(k * 1.61, 2.55, 2.5), Vector3(0.05, 1.1, 9.5), P.wall(Color(0.16, 0.16, 0.17), P.SHEET, 1.0, 3.0, 1))
		for z in [-7.6, -5.8, -4.0, 4.0, 5.8, 7.6]: s.box(Vector3(k * 0.72, 0.17, z), Vector3(0.13, 1.0, 1.0), under)
		s.box(Vector3(k * 0.75, 1.6, -10.83), Vector3(0.34, 0.22, 0.06), P.wall(Color(1.0, 0.95, 0.82), P.LAMP))
	s.box(Vector3(0, 2.75, -10.72), Vector3(2.1, 0.85, 0.12), P.wall(Color(0.05, 0.05, 0.06), P.CABIN, 1.05, 3.0)); s.box(Vector3(0, 3.95, -10.45), Vector3(0.5, 0.25, 0.3), P.wall(Color(1.0, 0.95, 0.82), P.LAMP)); s.box(Vector3(0, 4.5, 3), Vector3(1.8, 0.35, 6), grey)
	_engine = city.one(s.mesh(), city.mat("town"), 0.0, 0.0, true, train); var x := []; for i in COACHES: x.append(Transform3D.IDENTITY)
	var m := city.many(coach, x, city.mat("town"), 0.0, 0.0, true, train); m.custom_aabb = City.EVERYWHERE; _wagons = m.multimesh
	_front = city.many(city.edge._spark(), [Transform3D(Basis.IDENTITY, Vector3(0, 4.0, -10.9)), Transform3D(Basis.IDENTITY, Vector3(-0.75, 1.7, -11)), Transform3D(Basis.IDENTITY, Vector3(0.75, 1.7, -11))], city.mat("lights", "lights_train", {many = true, stays = true}), 0.0, 0.0, false, _engine, [Color(1.0, 0.95, 0.82) * 2.6, Color(1.0, 0.95, 0.82) * 1.6, Color(1.0, 0.95, 0.82) * 1.6], [Color(2.4, 0, 1), Color(1.4, 0, 1), Color(1.4, 0, 1)])
	for e in ["ogg", "mp3", "wav"]:
		var f := "res://audio/train.%s" % e
		if _sound == null and ResourceLoader.exists(f): _sound = AudioStreamPlayer3D.new(); _sound.stream = load(f); _sound.unit_size = 38.0; _sound.max_distance = 900.0; _sound.attenuation_filter_cutoff_hz = 3500.0; train.add_child(_sound)
	_wait = randf_range(60.0, 200.0)
func send(from := 0.0) -> void:
	if train == null or moving: return
	_way = 1.0 if randf() < 0.5 else -1.0; _speed = randf_range(80.0, 100.0) / 3.6; _at = from; moving = true; train.visible = true
	if _sound: _sound.play()
	_roll(0.0)
func _place(s: float) -> Transform3D:      # the middle of a wagon s metres down its way, standing on both its ends
	var q := func(t: float) -> Vector3: var u := t if _way > 0.0 else length - t; var p := on(u); return Vector3(p.x, level(u) + 0.17, p.y)
	var a: Vector3 = q.call(s + 9.0); var b: Vector3 = q.call(s - 9.0); var z := (b - a).normalized(); var x := Vector3.UP.cross(z).normalized(); return Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)
func _roll(dt: float) -> void:
	_at += _speed * dt; _engine.transform = _place(_at)
	for i in COACHES: _wagons.set_instance_transform(i, _place(_at - 24.0 - i * LONG))
	_front.visible = city.lamps > 0.01
	if _sound:      # heard from its nearest wagon
		var c := get_viewport().get_camera_3d(); if c == null: return
		var best := _engine.position; for i in COACHES: var p := _wagons.get_instance_transform(i).origin; if p.distance_squared_to(c.global_position) < best.distance_squared_to(c.global_position): best = p
		_sound.position = best
	if _at > length + 300.0: moving = false; train.visible = false; _wait = randf_range(240.0, 480.0) - length / _speed; if _sound: _sound.stop()
func _process(dt: float) -> void:
	if train == null: return
	if moving: _roll(dt); return
	_wait -= dt
	if _wait <= 0.0: send()
