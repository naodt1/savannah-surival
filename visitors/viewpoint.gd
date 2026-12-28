class_name Viewpoint
extends Node3D
## A parked car and a few people beside it, by day. When a lion comes near they walk to the car and get in, the guide last.
enum {NOBODY, OUTSIDE, GOING_IN, INSIDE, AWAY}
var V: Visitors
var number := 0
var car: SafariCar
var state := NOBODY
var at := Vector2.ZERO; var heading := 0.0
var folk: Array[Dictionary] = []      # {n, i (seat), who, spot, p, h, t, thing, in_}
var scared := false; var _spot := []      # where the car stands
var raid: Raid; var _met := 0.0; var _shut := -1.0; var _alone := 0.0; var bodies: Array[Dictionary] = []; var _safe := 0.0; var _tick := 0; var _there := false
func place(p: Vector2, h: float) -> void:
	at = p; heading = h; var f := Vector2(-sin(h), -cos(h)); var best := p - f * 3.0; var room := -INF
	for back: float in [3.0, 4.5, 6.0]:                        # the car stands crosswise a little behind, its right side to the view
		for side: float in [0.0, 3.0, -3.0, 6.0, -6.0]:
			var q := p - f * back + Vector2(-f.y, f.x) * side; var r := 3.0; for o: Vector3 in V.world.near(q): r = minf(r, Vector2(o.x, o.y).distance_to(q) - o.z - 2.2)
			r -= absf(side) * 0.05 + back * 0.02; if r > room: room = r; best = q
	car = SafariCar.new(); car.V = V; car.number = number + 1; V.add_child(car); car.park(best, h + PI / 2.0); car.out = false; _spot = [best, h + PI / 2.0]
## Local to the car: x is towards the view.
func _world(l: Vector2) -> Vector2: var f := car.fwd(); return car.middle() + Vector2(-f.y, f.x) * l.x - f * l.y
func step(dt: float, jumped: bool) -> void:
	_tick += 1; var far := car.position.distance_to(V.eye()); var unseen := far > Visitors.FAR or jumped or _tick < 60 or V.hidden_from_view(car.position) and far > 90.0
	if _shut > V.day.days + 2.5: _shut = -1.0      # an older game was loaded
	var want := V.open() and V.day.days > _shut and Weather.rain < 0.25 and V.day.hour > Visitors.OPENS + 0.5 + number * 0.3 and V.day.hour < Visitors.CLOSES - 0.4
	if want != _there and (unseen or V.share() <= 0.0): 
		_there = want; if state == AWAY: _return()
		car.out = want
		if not want: _leave(); car._show(false)
	if not _there: return
	car.step(dt); _beasts(dt)
	if state == AWAY:                                          # back again when nobody is there to see it
		if not car.real and at.distance_to(Vector2(V.eye().x, V.eye().z)) > Visitors.FAR + 20.0: _return()
		return
	car._mark(car.real)
	if far > Visitors.CROWD * 1.25:
		if state != NOBODY: _leave()
	elif state == NOBODY and far < Visitors.CROWD: _arrive()
	if state == NOBODY: return
	if _tick % 10 == 0: _watch()
	for p in folk: if not p.in_: _one(p, dt)
func _leave() -> void:
	for p in folk: if p.n and not p.in_: V.give_back(p.n)
	folk.clear(); car._empty(); state = NOBODY; _end_raid(); _bury()
func _return() -> void: _end_raid(); _bury(); car._show(false); car.park(_spot[0], _spot[1]); state = NOBODY; folk.clear(); scared = false
## He comes running, or roars close by: everybody screams and runs for the car, and it drives off.
func panic() -> void:
	if scared or state == NOBODY or state == AWAY: return
	scared = true
	if state == INSIDE: _drive_off(); return
	var k := 0
	for p in folk: p.go = randf_range(0.05, 0.45) + (randf_range(0.8, 2.6) if p.spot.x > 7.0 else 0.0); if p.n and p.i > 0 and k < 2: k += 1; V.cried.emit(p.n, p.n is Tourist and p.n.woman, false)
	V.cried.emit(car, true, true); state = GOING_IN
func _drive_off() -> void:
	var w := V.way_on(car.middle(), car.fwd()); if w.is_empty(): state = INSIDE; _safe = 0.0; return
	folk.clear(); state = AWAY; scared = false; car._mark(false); car.ring = w[0]; car.at = w[1]; car.lane = 0.0; car.speed = 0.0; car._temper = 1.0; car.state = SafariCar.DRIVE; car.scare()
func _arrive() -> void:
	scared = false
	var r := RandomNumberGenerator.new(); r.seed = number * 77 + int(V.day.days) * 13; var many := r.randi_range(2, 5); state = OUTSIDE; var spots := [Vector2(2.3, -1.5), Vector2(3.7, 0.5), Vector2(4.3, 1.35), Vector2(3.4, -2.2), Vector2(2.5, 2.3)]
	for i in many:
		var l: Vector2 = spots[i] + Vector2(r.randf_range(-0.25, 0.25), r.randf_range(-0.25, 0.25))
		if i > 0 and i == many - 1 and r.randf() < 0.4: var out := Vector2(r.randf_range(8.0, 13.0), r.randf_range(-6.0, 6.0)); if V.world.is_free(_world(out), 0.6): l = out      # one of them always has to go a little closer
		folk.append({n = null, i = i, who = "guide" if i == 0 else ["tourist_f", "tourist_m"][(i + number) % 2], spot = l, p = _world(l), h = heading + r.randf_range(-0.4, 0.4), t = 0.0, thing = "binoculars" if i == 0 else ["camera", "phone", "camera", "binoculars"][(i + number) % 4], in_ = false, wait = i * 0.12, go = 0.0, id = i, pace = 0.0, down = false, hit = 0, lie = 0.0, up = i > 1, k = 0.0, yaw = 0.0})
	if V.nearest_lion(at) and _lion() < 75.0:                   # someone is already near: they are in the car
		for p in folk: p.n = V.someone(p.who); _get_in(p)
		state = INSIDE
func _lion() -> float:
	var l := V.nearest_lion(car.middle()); if l == null: return INF
	return Vector2(l.position.x, l.position.z).distance_to(car.middle())
# hyenas that come by go for the people who stand outside: see Raid
func raid_ready() -> bool: return state in [OUTSIDE, GOING_IN]
func raid_people() -> Array: return folk.filter(raid_open) + bodies
func raid_open(p: Dictionary) -> bool: return p in bodies or p.n != null and not p.in_ and state in [OUTSIDE, GOING_IN]
func raid_on() -> void: panic()
func raid_caught(p: Dictionary) -> void:
	if p.down or p.hit > 1: return
	p.down = true; p.hit += 1; p.lie = randf_range(1.8, 3.0); p.pace = 0.0; V.cried.emit(p.n, p.n is Tourist and p.n.woman, false); if p.n is Tourist: p.n.look_away(); p.n.fall(true)
func raid_killed(p: Dictionary) -> void:
	if not p in folk: return
	folk.erase(p); bodies.append({id = "dead_%d" % p.i, n = p.n, p = p.p, pace = 0.0, down = true, dead = true}); _shut = V.day.days + 2.0; if V.camp: V.camp.note.emit("The hyenas have killed a tourist")
	if p.i == 0 and not folk.is_empty(): var o: Dictionary = folk[0]; o.i = 0; o.id = 0; if o.in_: o.up = false; car.take_in(o)      # somebody has to drive
func _bury() -> void:
	for b in bodies:
		if not is_instance_valid(b.n): continue
		if b.n is Tourist: b.n.compose()
		V.give_back(b.n)
	bodies.clear()
func _end_raid() -> void:
	if raid: raid.clear(); _met = 90.0
	raid = null
func _beasts(dt: float) -> void:
	if raid:
		raid.step(dt); if raid.over or state == NOBODY or raid.stage == Raid.ATTACK and _alone > 9.0: _end_raid(); return
		_alone = _alone + dt if raid.stage == Raid.ATTACK and raid_people().is_empty() else 0.0
		if raid.stage == Raid.CREEP and state == OUTSIDE and _tick % 15 == 0:      # they have seen them: slowly to the car, all together
			var m := raid.nearest(at); if m and m.p2().distance_to(at) < 15.0 and raid.t > 42.0: state = GOING_IN; for p in folk: p.go = randf_range(0.3, 1.2) if p.i > 0 else 0.0
		return
	_met -= dt; if state != OUTSIDE or _met > 0.0 or _tick % 60: return
	var h := Raid.pick(get_tree(), at, 75.0, false); if h: raid = Raid.meet(h, self, at); raid.ring = 15.0; _alone = 0.0
func _watch() -> void:
	var dt := 10.0 / 60.0; var d := _lion(); var l := V.nearest_lion(car.middle()); var hurry := l.speed * 3.0 if l else 0.0; car.subject = V.sight(car.middle(), 95.0)
	var sees := 45.0 + hurry                                   # a lion in the grass is seen late
	if l and l.pose > 0: sees = 32.0
	elif l and l.rig.stalk > 0.5: sees = lerpf(28.0, 11.0, V.world.cover(l.position.x, l.position.z))
	if V.frightful(car.middle(), 60.0): panic()
	match state:
		OUTSIDE:
			if d < sees:
				state = GOING_IN; var k := 0; for p in folk: p.go = randf_range(0.2, 0.9) + k * 0.25 if p.i > 0 else 0.0; k += 1
		GOING_IN:
			if folk.is_empty(): scared = false; state = INSIDE
			elif folk.all(func(p: Dictionary) -> bool: return p.in_):
				state = INSIDE; _safe = 0.0; if scared: _drive_off()
		INSIDE:
			_safe = _safe + dt if d > 110.0 else 0.0
			if _safe > 20.0: state = OUTSIDE; for p in folk: _get_out(p)
func _get_in(p: Dictionary) -> void: p.in_ = true; car.crew.append(p); p.up = p.i > 1 and randf() < 0.6; car.take_in(p); p.t = randf_range(1.0, 3.0)
func _get_out(p: Dictionary) -> void:
	p.in_ = false; car.crew.erase(p); p.n.reparent(V, false); p.p = _world(_door(p)); p.h = heading; p.go = 0.0; p.t = 0.0
func _door(p: Dictionary) -> Vector2: return Vector2(1.25, -0.35 if p.i < 2 else 0.60)
func _one(p: Dictionary, dt: float) -> void:
	if p.n == null:
		p.wait -= dt; if p.wait > 0.0: return
		p.n = V.someone(p.who); p.n.reparent(V, false)
	if p.down:                                                 # pulled off their feet: up again, and on to the car
		p.lie -= dt; if p.lie < 0.0: p.down = false; p.go = 0.9; p.doing = ""; if p.n is Tourist: p.n.fall(false)
		return
	var to: Vector2 = p.p; var pace := 0.0; var seen: Node3D = car.subject if is_instance_valid(car.subject) else null; p.t -= dt
	if state == GOING_IN:
		p.go -= dt; var last: bool = scared or p.i > 0 or folk.all(func(o: Dictionary) -> bool: return o.i == 0 or o.in_); var goal := _world(_door(p) if last else Vector2(1.7, 1.5))      # the guide holds the door until everyone is in
		if p.go <= 0.0:
			if p.p.distance_to(goal) > 0.15: to = goal; pace = 4.8 if scared else 3.4 if _near else 2.1
			elif last: _get_in(p); return
	elif p.p.distance_to(_world(p.spot)) > 0.25: to = _world(p.spot); pace = 1.25
	if pace > 0.0:
		var v: Vector2 = (to - p.p).limit_length(pace * dt); p.p += v; p.h = lerp_angle(p.h, atan2(-v.x, -v.y), 1.0 - exp(-8.0 * dt))
		if p.get("doing", "") != "walk": p.doing = "walk"; p.n.act("run" if pace > 3.0 else "walk", 0.25); p.n.look_away()
	else:
		var face: float = heading if seen == null else atan2(-(seen.position.x - p.p.x), -(seen.position.z - p.p.y)); if p.get("doing", "") in ["talk", "listen"] and p.get("with", null): face = atan2(-(p.with.p.x - p.p.x), -(p.with.p.y - p.p.y))
		p.h = lerp_angle(p.h, face, 1.0 - exp(-1.8 * dt))
		if p.get("doing", "") == "walk" or p.t <= 0.0: _busy(p, seen)
	var by: Vector2 = p.p - Vector2(V.lion.position.x, V.lion.position.z); if by.length() < 1.5 and not V.lion.cub: p.p += (by.normalized() if by.length() > 0.05 else Vector2.RIGHT) * minf(1.5 - by.length(), 5.0 * dt)      # out of his way
	p.pace = pace; p.n.pace = pace; p.n.position = Vector3(p.p.x, V.world.ground(p.p.x, p.p.y), p.p.y); p.n.rotation.y = p.h; if _tick % 6 == 0: p.n.feet(V.world); _near = _lion() < 22.0
var _near := false
func _busy(p: Dictionary, seen: Node3D) -> void:
	p.t = randf_range(4.0, 11.0); var what := "stand"; var r := randf(); p.with = null; p.n.hold(p.thing)
	if state == GOING_IN: what = "stand"
	elif r < (0.7 if seen else 0.4): what = {camera = "photo", binoculars = "binoculars", phone = "phone"}[p.thing]
	elif r < (0.8 if seen else 0.5): what = "point"
	elif r < 0.92:
		var o: Dictionary = folk.pick_random(); if o != p and not o.in_ and o.p.distance_to(p.p) < 3.5: what = "talk"; p.with = o; if o.get("doing", "") == "stand": o.with = p; o.doing = "listen"; o.t = p.t; if o.n: o.n.act("listen", 0.4)
	p.doing = what; p.n.act(what, 0.45); if what == "photo" and car._click and randf() < 0.6: car._click.play()
	if seen: p.n.look_at_point(seen.global_position + Vector3.UP * 0.8)
	else: p.n.look_away()
