class_name CarKit
## Finds the models: your own from visitors/models/ when they are there, otherwise the ones that come with the game.
const DIR := "res://visitors/models/"
const SEATS := [Vector3(0.40, 0.70, -0.14), Vector3(-0.40, 0.70, -0.14), Vector3(0.43, 0.70, 0.97), Vector3(-0.43, 0.70, 0.97), Vector3(0.33, 0.70, 1.90), Vector3(-0.33, 0.70, 1.90)]      # the driver sits on the right
const SINK := -0.17               # how much lower they sit than a Tourist does by itself (seat cushions are 0.33 m above the floor)
const STANDS := [Vector3.ZERO, Vector3.ZERO, Vector3(0.31, 0.70, 0.52), Vector3(-0.31, 0.70, 0.50), Vector3(0.27, 0.70, 1.44), Vector3(-0.27, 0.70, 1.46)]
var own := false                  # a car model of the player's
var scene: PackedScene
var guests: Array[PackedScene] = []
var engine: AudioStream; var shutter: AudioStream
static func _find(base: String, ends: Array) -> Resource:
	for e: String in ends: if ResourceLoader.exists(base + e): return load(base + e)
	return null
func load_all() -> void:
	scene = _find(DIR + "car", [".glb", ".scn", ".tscn"]); own = scene != null
	if not own: scene = load("res://visitors/safari_car.scn")
	for i in range(1, 10): var g: PackedScene = _find(DIR + "tourist_%d" % i, [".glb", ".scn", ".tscn"]); if g: guests.append(g)
	engine = _find("res://audio/car_engine", [".ogg", ".mp3", ".wav"]); shutter = _find("res://audio/camera_shutter", [".ogg", ".mp3", ".wav"])
	if engine is AudioStreamWAV: engine.loop_mode = AudioStreamWAV.LOOP_FORWARD; engine.loop_end = int(engine.get_length() * engine.mix_rate)
	elif engine: engine.loop = true
func guest() -> Node3D: return Guest.of(guests.pick_random()) if not guests.is_empty() else null
## A car ready to drive: {node, wheels (front left, front right, rear left, rear right), radius, base, track, seats, stands, length}.
func car() -> Dictionary:
	var n: Node3D = scene.instantiate()
	if own: return _fit(n)
	var w: Array[Node3D] = []; for k in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]: w.append(n.get_node(k))
	return {node = n, wheels = w, radius = 0.402, base = 3.1, track = 1.53, seats = SEATS, stands = STANDS, steer = n.get_node("Steer")}
static func _meshes(n: Node, out: Array) -> Array:
	if n is MeshInstance3D: out.append(n)
	for c in n.get_children(): _meshes(c, out)
	return out
static func _named(n: Node, part: String, out: Array) -> Array:
	var nm := String(n.name).to_lower(); if n is Node3D and nm.contains(part) and not nm.contains("steer"): out.append(n); return out
	for c in n.get_children(): _named(c, part, out)
	return out
## Where a node is inside `top`, without needing the scene tree.
static func _within(n: Node3D, top: Node3D) -> Transform3D:
	var x := Transform3D(); var k: Node = n
	while k != top and k is Node3D: x = k.transform * x; k = k.get_parent()
	return x
static func _bounds(n: Node3D, top: Node3D) -> AABB:
	var b := AABB(); var first := true
	for m: MeshInstance3D in _meshes(n, []): var q := _within(m, top) * m.get_aabb(); b = q if first else b.merge(q); first = false
	return b
## A foreign model is made 4.9 m long and stood on its wheels, with the point between its axles in the middle.
func _fit(n: Node3D) -> Dictionary:
	var top := Node3D.new(); top.add_child(n); var b := _bounds(n, top); var turn := Basis(); if b.size.x > b.size.z * 1.15: turn = Basis(Vector3.UP, -PI / 2.0)
	n.transform = Transform3D(turn, Vector3.ZERO) * n.transform; b = _bounds(n, top); n.transform = Transform3D(Basis.from_scale(Vector3.ONE * 4.9 / maxf(b.size.z, 0.01)), Vector3.ZERO) * n.transform; b = _bounds(n, top)
	n.position -= Vector3(b.get_center().x, b.position.y, b.get_center().z); var corners := [[], [], [], []]; var box := [AABB(), AABB(), AABB(), AABB()]
	for w: Node3D in _named(n, "wheel", []):
		var q := _bounds(w, top); if q.size == Vector3.ZERO or q.get_center().y > q.size.y * 0.75: continue      # not the spare
		var i := (0 if q.get_center().z < 0.0 else 2) + int(q.get_center().x > 0.0); box[i] = q if corners[i].is_empty() else box[i].merge(q); corners[i].append(w)
	var out: Array[Node3D] = []; var r := 0.4; var base := 3.0; var track := 1.5
	if corners.all(func(c: Array) -> bool: return not c.is_empty()):
		r = box[0].size.y * 0.5; base = absf(box[2].get_center().z - box[0].get_center().z); track = absf(box[1].get_center().x - box[0].get_center().x); var mid: float = (box[0].get_center().z + box[2].get_center().z) * 0.5; n.position.z -= mid
		for i in 4:                                             # each wheel turns round its own middle
			var p := Node3D.new(); p.position = box[i].get_center() - Vector3(0, 0, mid); top.add_child(p); out.append(p)
			for w: Node3D in corners[i]: var x := _within(w, top); w.owner = null; w.get_parent().remove_child(w); p.add_child(w); w.transform = p.transform.affine_inverse() * x
	var seats := []; var stands := []
	for i in range(1, 10):                                     # seat_1 is the driver's; stand_3 is where the one from seat_3 stands up
		var a := _named(n, "seat_%d" % i, []); var b2 := _named(n, "stand_%d" % i, []); if a.is_empty(): break
		seats.append(_within(a[0], top).origin); stands.append(_within(b2[0], top).origin if not b2.is_empty() else Vector3.ZERO)
	return {node = top, wheels = out, radius = r, base = base, track = track, seats = seats, stands = stands, steer = null}
