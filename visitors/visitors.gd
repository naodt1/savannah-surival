class_name Visitors
extends Node3D
## Safari cars on the dirt tracks and tourists at the viewpoints, by day. Guides keep their distance and never chase anything.
var world: Savanna
var lion: Lion
var lions: Array[Lion] = []
var herds: Array[Herd] = []
var day: Daytime
var tracks: Array[PackedVector2Array] = []      # x, z; the first and last point are gates or viewpoints
var lookouts: Array[Vector3] = []               # x, z, heading: where people may stand outside
var clear := 3.5                                # half the width a track needs
var amount := 1.0                               # 0 = no cars and no tourists at all
const OPENS := 6.5; const CLOSES := 18.5
const NEAR := 330.0; const FAR := 360.0         # closer than NEAR a car is real, beyond FAR only a point on its way
const CROWD := 150.0                            # people are only there when they can be seen
const STEP := 2.0                               # metres between two points of a route
const BIG := {elephant = 2.3, rhino = 1.7, giraffe = 1.6, buffalo = 1.5, leopard = 0.9, cheetah = 0.9}      # worth stopping for, and how much room they need
var rings: Array[Dictionary] = []               # each track as a round trip
var cars: Array[SafariCar] = []
var points: Array[Viewpoint] = []
var kit := CarKit.new()
var camp: Camp
var built := false
signal cried(who: Node3D, woman: bool, many: bool)      # somebody screams
var _beat := 0; var _seen := -1.0; var _idle := {}

func _ready() -> void: add_to_group("people")
## He charges, or walks right up to them. Someone who only passes by, or lies there, frightens nobody.
func frightful(p: Vector2, reach := 45.0) -> bool:
	if lion == null or not lion.visible: return false
	if lion.rushing(p, reach): return true
	var v := p - Vector2(lion.position.x, lion.position.z); return lion.pose == 0 and lion.speed > 0.8 and v.length() < 11.0 and Vector2(-sin(lion.heading), -cos(lion.heading)).dot(v.normalized()) > 0.3
func roar_heard(from: Vector3) -> void:
	for c in traffic(): if c.real and c.position.distance_to(from) < 55.0: c.scare()
	for v in points: if v.state != Viewpoint.NOBODY and v.car.position.distance_to(from) < 60.0: v.panic()
## Every car that may be met on a track.
func traffic() -> Array[SafariCar]:
	var l := cars.duplicate(); for v in points: if v.state == Viewpoint.AWAY: l.append(v.car)
	if camp: for c in camp.cars: if c.out and c.state != SafariCar.PARKED: l.append(c)
	return l
## The place on a track where a car that stands beside it can best drive on: [the route, where].
func way_on(p: Vector2, f: Vector2) -> Array:
	var best := []; var bs := INF
	for r in rings:
		for k: int in r.p.size():
			var d: float = r.p[k].distance_to(p + f * 6.0); if d > 40.0: continue
			var s := d + 9.0 * (1.0 - f.dot((r.p[(k + 1) % r.p.size()] - r.p[k]).normalized())); if s < bs: bs = s; best = [r, k]
	return best
func build() -> void:
	kit.load_all(); await world._breathe()
	for t in tracks:
		if t.size() > 1: rings.append(_ring(t)); await world._breathe()
	var long := 0.0; for r in rings: long += r.p.size() * STEP
	for i in clampi(2 + int(long / 2000.0), 2, 4) if long > 0.0 else 0:
		var c := SafariCar.new(); c.V = self; c.number = i; add_child(c); cars.append(c); _send(c); await world._breathe()
	for l in lookouts: var v := Viewpoint.new(); v.V = self; v.number = points.size(); add_child(v); v.place(Vector2(l.x, l.y), l.z); points.append(v); await world._breathe()
	for who: String in ["guide", "tourist_m", "tourist_f", "tourist_m", "tourist_f", "tourist_f"]: give_back(_new(who)); await world._breathe()      # some people ready, the rest when they are needed
	built = true

# ---------------------------------------------------------------- who is about
## The player's own choice in the settings: none, some, many.
func share() -> float: return clampf(amount, 0.0, 1.0) * float([0.0, 0.5, 1.0][clampi(int(Options.v.get("cars", 2)), 0, 2)])
func open() -> bool: return share() > 0.0 and day.hour >= OPENS and day.hour < CLOSES
func dark() -> bool: return Savanna.daylight < 0.93
func eye() -> Vector3: var c := get_viewport().get_camera_3d(); return c.global_position if c else lion.position
func hidden_from_view(p: Vector3) -> bool: var c := get_viewport().get_camera_3d(); return c != null and (c.global_basis.z.dot(p - c.global_position) > 0.0 or not c.is_position_in_frustum(p + Vector3.UP))
func _physics_process(dt: float) -> void:
	if not built: return
	_beat += 1; var jumped := _seen >= 0.0 and absf(day.days - _seen) > 0.04; _seen = day.days      # time was skipped: nobody saw what they did meanwhile
	var there := mini(ceili(cars.size() * share()), cars.size()) if open() else 0
	for i in cars.size():
		var c := cars[i]; var want := i < there
		if want and not c.out and (jumped or c.pause <= 0.0): _send(c)
		if c.out and not want and (jumped or share() <= 0.0 or c.real == false or c.position.distance_to(eye()) > 120.0 and hidden_from_view(c.position)): c.go_home()
		c.step(dt)
	for v in points: v.step(dt, jumped)
	if _beat % 10 == 0: Lion.runners.cars = traffic().filter(func(c: SafariCar) -> bool: return c.real and c.state == SafariCar.FLEE).map(func(c: SafariCar) -> Vector2: return c.middle()) + points.filter(func(v: Viewpoint) -> bool: return v.scared and v.state == Viewpoint.GOING_IN).map(func(v: Viewpoint) -> Vector2: return v.car.middle())
## Puts a car somewhere on a track, out of the player's sight and away from the others.
func _send(c: SafariCar) -> void:
	if rings.is_empty(): return
	var total := 0; for r in rings: total += r.p.size()
	for tries in 30:
		var k := randi() % total; var ring := rings[0]
		for r in rings:
			ring = r; if k < r.p.size(): break
			k -= r.p.size()
		var p: Vector2 = ring.p[k]; var e := eye()
		if tries < 29 and (p.distance_to(Vector2(e.x, e.z)) < FAR or cars.any(func(o: SafariCar) -> bool: return o != c and o.out and o.flat().distance_to(p) < 250.0)): continue
		if p.distance_to(Vector2(e.x, e.z)) < 150.0: return
		c.start(ring, k); return
## What lives within reach, and how much room it needs: [node, where, how it moves, radius, worth watching].
func about(p: Vector2, reach: float) -> Array:
	var out := []
	for l: Lion in get_tree().get_nodes_in_group("lions"):
		var q := Vector2(l.position.x, l.position.z); if l.visible and q.distance_to(p) < reach: out.append([l, q, Vector2(l.velocity.x, l.velocity.z), 0.9 if l.size > 0.6 else 0.6, true])
	for h in herds:
		if h.asleep or h.centre.distance_to(p) > reach + 60.0: continue
		var big := BIG.has(h.kind)
		for m in h.members: var q := m.p2(); if m.visible and q.distance_to(p) < reach: out.append([m, q, m.fwd() * m.speed, float(BIG.get(h.kind, 0.9)), big and m.alive()])
	return out
## The best thing to look at from here, or null.
func sight(p: Vector2, reach: float, found: Array = []) -> Node3D:
	var best: Node3D = null; var bs := INF
	for t in (about(p, reach) if found.is_empty() else found):
		if not t[4]: continue
		var s: float = t[1].distance_to(p) * (0.45 if t[0] is Lion else 0.6 if t[0].herd is Cats else 1.0)
		if s < bs and t[1].distance_to(p) < reach: bs = s; best = t[0]
	return best
func nearest_lion(p: Vector2) -> Lion:
	var best: Lion = null; var bd := INF
	for l: Lion in get_tree().get_nodes_in_group("lions"): var d := Vector2(l.position.x, l.position.z).distance_to(p); if d < bd and l.visible: bd = d; best = l
	return best
## Animals are used to cars: they only walk aside when one comes very close.
func make_way(p: Vector2, found: Array) -> void:
	for t in found:
		var m := t[0] as Prey
		if m == null or m.state != Prey.GRAZE or t[1].distance_to(p) > 12.0: continue
		m.rig.graze = 0.0; m._goal = t[1] + (t[1] - p).normalized() * 9.0; m._timer = 5.0

# ---------------------------------------------------------------- where a car stands, others walk round it
func block(o: Vector3) -> void: world.add_obstacle(o)
func unblock(o: Vector3) -> void:
	world.obstacles.erase(o)
	for i in 9: world.near(Vector2(o.x + (i % 3 - 1) * 16.0, o.y + (i / 3 - 1) * 16.0)).erase(o)

# ---------------------------------------------------------------- people, used again and again
func _new(who: String) -> Node3D:
	var p: Node3D = kit.guest() if who.begins_with("tourist") else Camp.make(who) if who.begins_with("camp_") else null
	if p == null: p = Tourist.make(who, randi())
	p.set_meta("who", who); add_child(p); return p
func someone(who: String) -> Node3D:
	var l: Array = _idle.get(who, []); var p: Node3D = l.pop_at(randi() % l.size()) if not l.is_empty() else _new(who)
	p.visible = true; p.process_mode = Node.PROCESS_MODE_INHERIT; return p
func give_back(p: Node3D) -> void:
	p.visible = false; p.process_mode = Node.PROCESS_MODE_DISABLED; if p.get_parent() != self: p.reparent(self, false)
	p.look_away(); var who: String = p.get_meta("who"); if not _idle.has(who): _idle[who] = []
	_idle[who].append(p)

# ---------------------------------------------------------------- routes
## A smooth line through the points of a track, one point every `step` metres. The land can draw its tracks with the same line.
static func smooth(t: PackedVector2Array, step := STEP) -> PackedVector2Array:
	var out := PackedVector2Array(); var n := t.size(); var ring := t[0].distance_to(t[n - 1]) < 4.0 and n > 3; var left := 0.0
	for i in n - 1:
		var b := t[i]; var c := t[i + 1]; var a := t[i - 1] if i > 0 else t[n - 2] if ring else b * 2.0 - c; var d := t[i + 2] if i < n - 2 else t[1] if ring else c * 2.0 - b
		var l := b.distance_to(c); if l < 0.01: continue
		var ma := (c - a) * l / maxf(a.distance_to(b) + l, 0.01); var mb := (d - b) * l / maxf(l + c.distance_to(d), 0.01); var fine := maxi(int(l * 2.0), 2); var was := b
		for k in range(1, fine + 1):
			var u := k / float(fine); var u2 := u * u; var u3 := u2 * u; var p := b * (2.0 * u3 - 3.0 * u2 + 1.0) + ma * (u3 - 2.0 * u2 + u) + c * (3.0 * u2 - 2.0 * u3) + mb * (u3 - u2); var seg := was.distance_to(p)
			while left <= seg: out.append(was.lerp(p, left / maxf(seg, 0.001))); left += step
			left -= seg; was = p
	return out
## The way there, a turning loop, the way back and another loop. A track that closes on itself is just driven round.
func _ring(t: PackedVector2Array) -> Dictionary:
	var line := smooth(t); var p := PackedVector2Array(); var round_trip := t[0].distance_to(t[t.size() - 1]) < 4.0 and t.size() > 3
	if round_trip: p = line
	else:
		var a := _loop(line); var rev := line.duplicate(); rev.reverse(); var b := _loop(rev); var n := line.size()
		p.append_array(line.slice(b[0], n - a[0])); p.append_array(a[1]); p.append_array(rev.slice(a[0], n - b[0])); p.append_array(b[1])
	var n := p.size(); var v := PackedFloat32Array(); v.resize(n)
	for i in n:                                               # how fast each bend can be taken
		var d1 := p[i] - p[(i - 3 + n) % n]; var d2 := p[(i + 3) % n] - p[i]; var bend := absf(d1.angle_to(d2)) / maxf((d1.length() + d2.length()) * 0.5, 0.5)
		var hill := absf(world.ground(p[(i + 2) % n].x, p[(i + 2) % n].y) - world.ground(p[i].x, p[i].y)) / 4.0; v[i] = clampf(sqrt(1.5 / maxf(bend, 0.001)), 2.2, 8.3) * lerpf(1.0, 0.55, smoothstep(0.10, 0.35, hill))
	for lap in 2: for k in n: var i := (n * 2 - 1 - k) % n; v[i] = minf(v[i], sqrt(v[(i + 1) % n] ** 2 + 2.0 * 0.9 * STEP))
	var w := PackedFloat32Array(); w.resize(n)                # and how fast in a fright
	for i in n: var d1 := p[i] - p[(i - 3 + n) % n]; var d2 := p[(i + 3) % n] - p[i]; w[i] = clampf(sqrt(3.4 / maxf(absf(d1.angle_to(d2)) / maxf((d1.length() + d2.length()) * 0.5, 0.5), 0.001)), 3.0, 12.5)
	for lap in 2: for k in n: var i := (n * 2 - 1 - k) % n; w[i] = minf(w[i], sqrt(w[(i + 1) % n] ** 2 + 2.0 * 2.6 * STEP))
	return {p = p, v = v, w = w, closed = round_trip}
## A way that ends: it is driven once, and the car stops at its last point.
func way(points: PackedVector2Array) -> Dictionary:
	var p := smooth(points); var n := p.size(); var v := PackedFloat32Array(); var w := PackedFloat32Array(); v.resize(n); w.resize(n)
	for i in n:
		var a := p[maxi(i - 3, 0)]; var b := p[mini(i + 3, n - 1)]; var bend := absf((p[i] - a).angle_to(b - p[i])) / maxf(a.distance_to(b) * 0.5, 0.5) if i > 0 and i < n - 1 else 0.0
		v[i] = clampf(sqrt(1.5 / maxf(bend, 0.001)), 2.2, 8.3); w[i] = clampf(sqrt(3.4 / maxf(bend, 0.001)), 3.0, 12.5)
	v[n - 1] = 0.0; w[n - 1] = 0.0
	for k in range(n - 2, -1, -1): v[k] = minf(v[k], sqrt(v[k + 1] ** 2 + 2.0 * 0.9 * STEP)); w[k] = minf(w[k], sqrt(w[k + 1] ** 2 + 2.0 * 1.6 * STEP))
	return {p = p, v = v, w = w, closed = false, open = true}
## An even bend from one place and direction to another.
static func bend(a: Vector2, da: Vector2, b: Vector2, db: Vector2, n := 8) -> PackedVector2Array:
	var l := a.distance_to(b) * 0.42; var out := PackedVector2Array(); for i in n + 1: out.append(a.bezier_interpolate(a + da * l, b - db * l, b, float(i) / n))
	return out
## The place near the end of a line where a car can turn round: [how many points before the end, the loop].
func _loop(line: PackedVector2Array) -> Array:
	const R := 7.0; var n := line.size(); var best := [mini(10, n / 3), PackedVector2Array()]; var bs := -INF
	for back in range(10, maxi(11, mini(60, n / 3)), 3):
		var o := line[n - 1 - back]; var dir := (line[n - 1 - back] - line[maxi(n - 5 - back, 0)]).normalized()
		for s: float in [1.0, -1.0]:
			var side := Vector2(-dir.y, dir.x) * s; var q := PackedVector2Array(); var c0 := o - side * R; var c1 := o + dir * R * sqrt(3.0); var room := 3.0; var a0 := side.angle()
			for i in 4: q.append(c0 + Vector2.from_angle(a0 - s * i * PI / 12.0 * 1.0) * R)
			var a1 := (c0 - c1).angle(); for i in range(1, 19): q.append(c1 + Vector2.from_angle(a1 + s * i * deg_to_rad(300.0) / 18.0) * R)
			var c2 := o + side * R; var a2 := (c1 - c2).angle(); for i in range(1, 4): q.append(c2 + Vector2.from_angle(a2 - s * i * PI / 12.0) * R)
			for e in q:
				for ob: Vector3 in world.near(e): room = minf(room, Vector2(ob.x, ob.y).distance_to(e) - ob.z)
				room = minf(room, Savanna.pool_dist(e) - 10.0)
				for l in lookouts: room = minf(room, Vector2(l.x, l.y).distance_to(e) - 11.0)      # the parked car and its people
			var score := room - back * 0.012; if score > bs: bs = score; best = [back, q]
	return best
