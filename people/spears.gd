class_name Spears
extends Node3D
## Every spear in the air, whoever threw it: the watchman of the camp or the young men of the village. It wounds lions, and it sends hyenas and leopards running.
const SPEED := 19.0
var world: Savanna
signal landed(at: Vector3, who: Node3D)      # who: the lion or animal it hit, or null
var _fly: Array[Dictionary] = []; static var _mesh: ArrayMesh; static var _sounds: Array[AudioStream] = []
func clear() -> void:
	for s in _fly: s.n.queue_free()
	_fly.clear()
static func size_of(foe: Node3D) -> float: return (foe as Lion).size if foe is Lion else 0.75
static func moving(foe: Node3D) -> Vector3:
	if foe is Lion: return Vector3((foe as Lion).velocity.x, 0, (foe as Lion).velocity.z)
	var m := foe as Prey; return Vector3(m.fwd().x, 0, m.fwd().y) * m.speed
## Thrown at somebody, a little ahead of him, and never quite where it was meant to go.
func fling(from: Vector3, foe: Node3D, steady := 1.0) -> void:
	var to := foe.position + Vector3.UP * 0.55 * size_of(foe); var dist := from.distance_to(to); var t := dist / SPEED
	to += moving(foe) * t * 0.45 + Vector3(randfn(0.0, 1.0), 0, randfn(0.0, 1.0)) * (0.25 + dist * 0.032) / steady; var n := MeshInstance3D.new(); if _mesh == null: _mesh = _make()
	n.mesh = _mesh; n.visibility_range_end = 120.0; add_child(n); n.global_position = from; var a := AudioStreamPlayer3D.new(); a.unit_size = 7.0; a.max_distance = 110.0; a.bus = "Animals"; n.add_child(a)
	while t < dist / SPEED * 2.4 and not _clear(from, to, t): t *= 1.18      # a rise in between: throw higher
	_fly.append({n = n, v = (to - from) / t + Vector3.UP * 4.9 * t, age = 0.0, stuck = false, at = foe, a = a}); _along(n, _fly[-1].v)
func _clear(from: Vector3, to: Vector3, t: float) -> bool:
	for i in range(1, 10): var q := i / 10.0; var p := from.lerp(to, q); if p.y + 4.9 * t * t * q * (1.0 - q) < world.ground(p.x, p.z) + lerpf(0.9, 0.62, q): return false
	return true
func _along(n: Node3D, v: Vector3) -> void: n.global_basis = Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT)
func _thud(s: Dictionary) -> void:
	if _sounds.is_empty(): for i in 2: _sounds.append(load("res://audio/spear%d.wav" % (i + 1)))
	s.stuck = true; s.a.stream = _sounds.pick_random(); s.a.pitch_scale = randf_range(0.92, 1.08); s.a.play()
func _hits(s: Dictionary, at: Vector3) -> bool:
	for l: Lion in get_tree().get_nodes_in_group("lions"):
		var o := at - l.position; if l.cub or not l.visible or o.y < -0.1 or o.y > 1.25 * l.size or Vector2(o.x, o.z).length() > 0.75 * l.size: continue
		l.struck((s.v as Vector3).normalized() * 2.4, randf_range(0.10, 0.16), "a spear"); landed.emit(at, l); return true
	if is_instance_valid(s.at) and s.at is Prey:
		for m in (s.at as Prey).herd.members:
			var o := at - m.position; if not m.alive() or o.y < -0.1 or o.y > 1.2 or Vector2(o.x, o.z).length() > 0.85: continue
			m.speared(); landed.emit(at, m); return true
	return false
func _physics_process(dt: float) -> void:
	for s in _fly.duplicate():
		var n: MeshInstance3D = s.n; s.age += dt; var c := get_viewport().get_camera_3d()
		if s.stuck:
			if s.age > 90.0 and (c == null or not c.is_position_in_frustum(n.global_position)) or s.age > 300.0: n.queue_free(); _fly.erase(s)
			continue
		s.v += Vector3.DOWN * 9.8 * dt; n.global_position += (s.v as Vector3) * dt; _along(n, s.v); var at := n.global_position; var g := world.ground(at.x, at.z)
		if _hits(s, at): _thud(s); n.global_position = Vector3(at.x, g + 0.05, at.z) + n.global_basis.x * 0.6; n.global_basis = Basis(Vector3.UP, randf() * TAU)      # drops beside him
		elif at.y < g + 0.55: s.v.y = minf(s.v.y, -9.0); _along(n, s.v); _thud(s); n.global_position.y = g + 0.62; get_tree().call_group("dust", "puff", Vector3(at.x, g + 0.05, at.z), 0.5); landed.emit(at, null)
## The long blade in front (-Z), a short wooden grip, the iron spike behind.
static func _make() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(z0: float, z1: float, r0: Vector2, r1: Vector2, c: Color) -> void:
		for i in 6:
			var a := Vector2.from_angle(TAU * i / 6.0); var b := Vector2.from_angle(TAU * (i + 1) / 6.0); var q := [Vector3(a.x * r0.x, a.y * r0.y, z0), Vector3(b.x * r0.x, b.y * r0.y, z0), Vector3(a.x * r1.x, a.y * r1.y, z1), Vector3(b.x * r1.x, b.y * r1.y, z1)]
			for k: int in [0, 1, 2, 1, 3, 2]: st.set_color(c); st.set_normal(Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0).normalized()); st.set_uv(Vector2(0 if c.r > c.b * 1.2 else 2, 0)); st.add_vertex(q[k])
	var iron := Color(0.50, 0.51, 0.53); add.call(-1.05, -0.95, Vector2(0.001, 0.001), Vector2(0.024, 0.005), iron); add.call(-0.95, -0.28, Vector2(0.024, 0.005), Vector2(0.018, 0.006), iron); add.call(-0.28, -0.18, Vector2(0.018, 0.006), Vector2(0.010, 0.010), iron); add.call(-0.18, 0.25, Vector2(0.013, 0.013), Vector2(0.013, 0.013), Color(0.30, 0.18, 0.11)); add.call(0.25, 0.95, Vector2(0.009, 0.009), Vector2(0.004, 0.004), iron)
	var m := st.commit(); var mat := ShaderMaterial.new(); mat.shader = load("res://village/prop.gdshader"); m.surface_set_material(0, mat); return m
