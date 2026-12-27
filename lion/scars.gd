class_name Scars
## The marks fights leave. A scar is red for some days, then pale skin where no fur grows back. It is never passed on to cubs.
## Each is {k: 0 claws 1 gash 2 bite 3 torn ear, p: place, d: along, o: outwards, l: half length, b: bend, t: the day it happened}, all in the resting body.
const MOST := 9
const HEAL := 5.0                 # days in the game until it is pale
static var today := 0.0
static var _p := PackedVector3Array(); static var _n := PackedVector3Array()
## Places on the skin, with the way they face.
static func _skin() -> void:
	if _p.size(): return
	var s: Node = load("res://lion/lion_model.scn").instantiate(); var a: Array = (s.get_node("Body") as MeshInstance3D).mesh.surface_get_arrays(0); var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in n.size(): if c[i * 4 + 3] < 1.5: _p.append(Vector3(c[i * 4], c[i * 4 + 1], c[i * 4 + 2])); _n.append(n[i])
	s.free()
static func _in(part: String, p: Vector3, n: Vector3) -> bool:
	match part:
		"face": return p.z < -1.03 and p.y > 0.90 and p.y < 1.13 and n.z < -0.05 and absf(p.x) > 0.02 and Vector3(absf(p.x), p.y, p.z).distance_to(Vector3(0.09, 1.05, -1.13)) > 0.030
		"shoulder": return p.z < -0.34 and p.z > -0.66 and p.y > 0.58 and p.y < 0.90 and absf(n.x) > 0.75
		"foreleg": return p.z < -0.40 and p.y > 0.26 and p.y < 0.56 and absf(n.x) > 0.7
		"flank": return p.z > -0.32 and p.z < 0.26 and p.y > 0.62 and p.y < 0.96 and absf(n.x) > 0.7
		"rump": return p.z > 0.24 and p.z < 0.56 and p.y > 0.58 and p.y < 0.94 and absf(n.x) > 0.6
		"hindleg": return p.z > 0.16 and p.y > 0.30 and p.y < 0.60 and absf(n.x) > 0.7
	return false
static func make(k: int, part: String, l: float, day := today) -> Dictionary:
	_skin(); var p := Vector3(0.13, 0.75, -0.48); var o := Vector3.RIGHT
	if k == 3: var sg: float = [-1.0, 1.0].pick_random(); p = Vector3(sg * randf_range(0.195, 0.222), randf_range(1.125, 1.19), -0.95); o = Vector3(sg, 0, 0)
	else:
		for i in 4000: var j := randi() % _p.size(); if _in(part, _p[j], _n[j]): p = _p[j]; o = _n[j]; break
	var down := Vector3(0, -1, 0) if part == "face" else Vector3(0, -0.75, 0.65); var d := (down - o * down.dot(o)).normalized().rotated(o, randf_range(-0.55, 0.55))
	return {k = k, p = [p.x, p.y, p.z], d = [d.x, d.y, d.z], o = [o.x, o.y, o.z], l = l, b = randf_range(-1.0, 1.0), t = day}
## New marks: the oldest small one makes room.
static func add(list: Array, s: Dictionary) -> void:
	list.append(s); while list.size() > MOST: list.pop_front()
## What a life of fights has left by this age. Males fight more.
static func wild(age: float, male: bool) -> Array:
	var out := []; var many := (age - 2.6) * (0.75 if male else 0.32) * randf_range(0.3, 1.5)
	for i in clampi(roundi(many), 0, 7):
		var r := randf(); var day := today - randf_range(2.0, 40.0)
		if r < 0.40: out.append(make(0, ["face", "face", "shoulder", "flank", "rump"].pick_random(), randf_range(0.05, 0.10), day)); if out[-1].p[2] < -1.0: out[-1].l = randf_range(0.032, 0.055)
		elif r < 0.62: out.append(make(1, ["shoulder", "flank", "rump", "foreleg"].pick_random(), randf_range(0.05, 0.12), day))
		elif r < 0.84: out.append(make(2, ["shoulder", "rump", "hindleg"].pick_random(), randf_range(0.035, 0.05), day))
		else: out.append(make(3, "ear", randf_range(0.014, 0.024), day))
	return out
## A blow has landed. `from` is where it came from, as the lion stands: negative z is in front of it.
static func blow(l: Lion, what: String, harm: float, from: Vector3) -> void:
	var small := 0.7 if l.cub else 1.0; var s := {}
	match what:
		"lion":
			if randf() > clampf(harm * 4.5, 0.08, 0.6): return
			var front := from.z < 0.1; var part: String = (["face", "face", "shoulder", "foreleg"] if front else ["rump", "flank", "hindleg"]).pick_random(); var r := randf()
			if front and r < 0.10: s = make(3, "ear", randf_range(0.013, 0.021))
			elif r < 0.72: s = make(0, part, (randf_range(0.032, 0.05) if part == "face" else randf_range(0.055, 0.10)) * small)
			else: s = make(2, "shoulder" if front else "rump", randf_range(0.035, 0.048) * small)
		"teeth": if randf() < 0.22: s = make(2, ["rump", "flank", "shoulder", "hindleg"].pick_random() if from.z > 0.1 else "shoulder", randf_range(0.035, 0.048) * small)
		"hyena": if randf() < 0.6: s = make(2, ["hindleg", "rump"].pick_random(), 0.036 * small)
		"horn": if randf() < 0.75: s = make(1, ["shoulder", "flank", "rump"].pick_random(), randf_range(0.07, 0.13))
		"crocodile": if randf() < 0.9: s = make(2, ["foreleg", "hindleg"].pick_random(), 0.045)
	if s.is_empty(): return
	add(l.scars, s); l.rig.show_scars(l.scars)
static func paint(m: ShaderMaterial, list: Array) -> void:
	var a := PackedVector4Array(); var b := PackedVector4Array(); var c := PackedVector4Array()
	for s in list:
		a.append(Vector4(s.p[0], s.p[1], s.p[2], float(s.l) + 10.0 * int(s.k))); b.append(Vector4(s.d[0], s.d[1], s.d[2], smoothstep(0.4, HEAL, today - float(s.t)))); c.append(Vector4(s.o[0], s.o[1], s.o[2], s.b))
	m.set_shader_parameter("scar_n", a.size()); if a.is_empty(): return
	while a.size() < MOST: a.append(Vector4.ZERO); b.append(Vector4.ZERO); c.append(Vector4.ZERO)
	m.set_shader_parameter("scar_a", a); m.set_shader_parameter("scar_b", b); m.set_shader_parameter("scar_c", c)
