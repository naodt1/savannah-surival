class_name Village
extends Node3D
## A Maasai homestead and its day. Everybody has a place for every hour; near the player they walk there, far away they simply are there.
## People are never hurt here, and they only answer a lion: first with shouts, then with raised spears, and a lion who leaves is left alone.
signal note(text: String)
signal cried(who: Node3D, woman: bool, many: bool)
var world: Savanna; var lion: Lion; var lions: Array[Lion] = []; var day: Daytime; var centre: Vector2; var graze: Vector2
var herd: Herd: 
	set(v): herd = v; _lead()
var home: Homestead
var wary := 0.0                          # 0 .. 1: a village that lost cattle keeps a sharper eye
const FOLK := ["moran", "man", "boy", "moran", "moran", "moran", "moran", "elder", "elder", "man", "woman", "woman", "woman", "old_woman", "girl", "boy", "girl"]
const MORANI := [0, 3, 4, 5, 6]; const HERDERS := [0, 1, 2]; const LEAVE := 90.0; const REACH := 22.0; const WARNING := 6.0
enum {CALM, SEEN, SPEARS}
var folk: Array[Dictionary] = []; var state := CALM; var foe: Lion
var _hour := -1.0; var _awake := false; var _tick := 0.0; var _notice := 0.0; var _press := 0.0; var _warn := 0.0; var _gone := 0.0; var _pause := 0.0; var _said := -1000.0; var _beat := 0.0; var _dance := 0.0; var _took := false
var _fly: Array[Dictionary] = []; var _spear: ArrayMesh
func _ready() -> void: add_to_group("people")
func build() -> void:
	home = Homestead.new(); home.world = world; home.centre = centre; home.graze = graze; add_child(home); await home.build(); _lead()
	for i in FOLK.size():
		var p := Person.make(FOLK[i], 400 + i * 7); add_child(p); p.visible = false; folk.append({n = p, i = i, goal = _house(i).door, at = Vector2.ZERO, face = centre, act = "stand", thing = "", run = false, inside = true, path = [], v = 0.0, herds = false, fresh = true, there = true, aim = 0.0, spears = 2, stuck = 0.0, wait = 0.0, turn = 0, act_now = "", thing_now = "-", scared = 0.0})
		p.released.connect(_thrown.bind(folk[-1])); await world._breathe()
	_spear = _make_spear(); forget()
func _lead() -> void:
	if home == null or herd == null or home.trail.is_empty(): return
	if herd is Cattle: var c := herd as Cattle; c.day = day; c.pen = Homestead.PEN; c.follow(home.trail, home.trail_gate, Vector3(centre.x, centre.y, Homestead.R), Homestead.PEN - 3.0)
func to_dict() -> Dictionary: return {wary = wary}
func from_dict(d: Dictionary) -> void: wary = d.get("wary", 0.0); forget()
## A saved game is put back, or months go by.
func forget() -> void:
	state = CALM; foe = null; _notice = 0.0; _press = 0.0; _warn = 0.0
	for s in _fly: s.n.queue_free()
	_fly.clear(); if folk.is_empty(): return
	_hour = day.hour; home.close(_want_shut()); home.burn(day.hour)
	for d in folk: d.spears = 2; d.scared = 0.0; d.wait = 0.0; d.aim = 0.0; d.turn = -1; d.herds = false; _daily(d); _put(d)
# ------------------------------------------------ the day
func _out() -> bool: return herd is Cattle and not (herd as Cattle).at_home()
func _want_shut() -> float: var h := day.hour; return 0.0 if _out() or h > 6.0 and h < 18.6 else 1.0
func _go(d: Dictionary, at: Vector2, face: Vector2, act: String, thing := "", inside := false) -> void:
	if (d.goal as Vector2).distance_to(at) > 0.6 or d.inside != inside: d.goal = at; d.path = []; d.fresh = true
	d.face = face; d.act = act; d.thing = thing; d.inside = inside; d.run = false
func _house(i: int) -> Dictionary: return home.houses[i % home.houses.size()]
func _sleep(d: Dictionary) -> void: var h: Dictionary = _house(d.i); _go(d, h.door, h.at, "stand", "", true)
func _round_fire(d: Dictionary, r: float, k: float) -> Vector2: return home.fire + Vector2.from_angle(d.i * 0.9 + k) * r
## Where somebody belongs at this hour.
func _daily(d: Dictionary) -> void:
	var h := day.hour; var i: int = d.i; var out := _out(); var night := h >= 20.4 or h < 5.5; var who: String = FOLK[i]
	if i in HERDERS and out: _herding(d); return
	if Weather.rain > 0.28: _sleep(d); return      # everybody goes in until it stops
	if night:
		if i == 3: _go(d, _round_fire(d, 1.9, 0.0), home.fire, "sit", "spear")
		elif i == 4: _go(d, home.pen_out + Vector2(2.2, 0).rotated(home._main + 1.57), home.on(home._main, 60.0), "lean" if int(h * 3.0) % 3 else "stand", "spear")
		else: _sleep(d)
		return
	if h > 16.5 and h < 18.45 and _dancing(d): return
	if h > 18.6:
		if who in ["woman"] and h < 19.3 and not out: _milk(d); return
		if who in ["girl", "boy"] and h > 19.6 or i == 12: _sleep(d); return
		_go(d, _round_fire(d, 2.6 + (i % 3) * 0.7, 0.4), home.fire, "sit" if i % 3 else "talk", "stick" if who == "elder" else ""); return
	match who:
		"woman":
			var own: Dictionary = _house(i - 9); var b := Vector2(sin(own.yaw), cos(own.yaw)); var s := Vector2(b.y, -b.x)
			if h < 7.0 and not out: _milk(d)
			elif h < 9.5 or h > 15.6: _carry(d, own.door)
			elif i == 10 and h < 14.0: _go(d, own.at + b * 2.25 + s * 1.2 * (1.0 if own.kind % 2 == 0 else -1.0), own.at + s * 1.2 * (1.0 if own.kind % 2 == 0 else -1.0), "squat" if int(h * 4.0) % 3 == 0 else "talk")      # plastering a wall
			else: var o: Dictionary = _house(2); _beads(d, o)
		"old_woman":
			if h < 7.2: _sleep(d)
			else: _beads(d, _house(2))
		"girl", "boy":
			if h < 7.6: _sleep(d)
			elif d.wait <= 0.0:                                  # they never stay anywhere long
				d.wait = randf_range(3.0, 8.0); var c := home.dance.lerp(_house(3).door, 0.5); _go(d, c + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 7.0), c, "squat" if randf() < 0.3 else "stand"); d.run = randf() < 0.7
		"moran":
			if h < 6.2: _sleep(d)
			elif i == 3: _go(d, home.gates[0].inner + Vector2(2.6, 0).rotated(home._main + 1.57), home.gates[0].outer, "lean" if int(h * 2.0) % 2 else "stand", "spear")
			elif i == 4: var g: Dictionary = home.gates[1 + int(h * 0.7) % 2]; _go(d, g.inner, g.outer, "stand", "spear")
			else: _go(d, home.shade + Vector2.from_angle(home._main + i * 1.3) * 3.6, home.shade, "stand" if i == 0 else "talk" if int(h * 6.0) % 2 == i % 2 else "listen", "stick")
		_:
			if h < 7.0: _sleep(d)
			else: _go(d, home.shade + Vector2.from_angle(home._main + 2.4 + i * 0.85) * 1.9, home.shade, "sit" if int(h * 5.0) % 3 != i % 3 else "talk", "stick" if who == "elder" else "")
func _beads(d: Dictionary, o: Dictionary) -> void: var b := Vector2(sin(o.yaw), cos(o.yaw)); var c: Vector2 = o.at + b * 5.4; _go(d, c + Vector2.from_angle(d.i * 1.7) * 1.05, c, "sit")
func _milk(d: Dictionary) -> void: var p := home.centre + Vector2.from_angle(d.i * 2.1) * 5.5; _go(d, p, p + Vector2.from_angle(d.i * 2.1 + 1.6), "squat", "calabash")
## Water and firewood: out of the back gate and home again.
func _carry(d: Dictionary, door: Vector2) -> void:
	if d.wait > 0.0 or not d.there and d.act == "stand" and d.thing == "calabash": return
	d.turn += 1; d.wait = randf_range(5.0, 11.0); var g: Dictionary = home.gates[1]; var far: Vector2 = (g.outer as Vector2) + Vector2.from_angle(g.a + 0.12 * (d.i - 11)) * 30.0
	_go(d, far if d.turn % 2 else door, centre, "stand", "calabash")
func _herding(d: Dictionary) -> void:
	var c := herd as Cattle; var i: int = d.i; var n := c.members.size()
	if not c.out():
		var back := day.hour > 12.0; var a := c.along - 6.0 if (i == 0) == back else c.along + n * c.GAP + 5.0 if i == 0 or back else c.along + (-4.0 if i == 1 else n * 0.5 * c.GAP); a = clampf(a, 0.0, c._long); var q := c.on_trail(a); var f := (c.on_trail(a + 1.0) - c.on_trail(a - 1.0)).normalized() * (-1.0 if back else 1.0)
		var side := 0.0 if i == 0 or absf(a - c.gate_at) < 9.0 or a < c.gate_at else 3.6 if i == 1 else -3.4; q += Vector2(-f.y, f.x) * side; var was: Vector2 = d.goal; _go(d, q, q + f * 8.0, "stand", "stick"); if was.distance_to(q) < 4.0: d.fresh = false
		d.herds = true; return
	var k := int(day.hour * 0.9 + i * 0.37); var g := c.centre + Vector2.from_angle(hash([k, i]) % 628 * 0.01) * (c.spread + 4.0 + i * 1.5); d.herds = true
	if d.turn != k or (d.goal as Vector2).distance_to(c.centre) > c.spread + 17.0: d.turn = k; _go(d, home._clear(g), c.centre, ["lean", "stand", "sit"][i] if k % 3 else ["stand", "lean", "stand"][i], "stick")
func _dancing(d: Dictionary) -> bool:
	var i: int = d.i; var way := (centre - home.dance).normalized(); var men := MORANI.filter(func(k: int) -> bool: return k != 0 or not _out())
	if i in men:
		var k := men.find(i); var up := int(_dance / 11.0) % men.size(); var two := int(_dance / 11.0 + 0.45) % men.size()
		if k == up or k == two: _go(d, home.dance + way.orthogonal() * (0.55 if k % 2 else -0.55), home.dance - way * 6.0, "jump", "stick")
		else: _go(d, home.dance + (way * 3.1).rotated((k - (men.size() - 1) * 0.5) * 0.5), home.dance, "sway", "stick")
		return true
	if FOLK[i] in ["woman", "girl"] and i != 12: _go(d, home.dance + (way * 4.4).rotated(1.35 + (i - 10) * 0.21), home.dance, "sway"); return true
	if i in [2, 15]: _go(d, home.dance + (way * 5.0).rotated(-1.3 - i * 0.03), home.dance, "listen"); return true
	return false
# ------------------------------------------------ walking
func _in(p: Vector2) -> bool: return p.distance_to(centre) < Homestead.R - 0.5
func _penned(p: Vector2) -> bool: return p.distance_to(centre) < Homestead.PEN - 0.3
func _route(a: Vector2, b: Vector2) -> Array:
	var r: Array = [a]; var tail: Array = [b]
	if _penned(a) != _penned(b): (r if _penned(a) else tail).insert(1 if _penned(a) else 0, home.on(home._main, Homestead.PEN - 2.5)); (r if _penned(a) else tail).insert(2 if _penned(a) else 0, home.pen_out)
	if _in(a) != _in(b):
		var g := home.gates[0]; var far := b if _in(a) else a; for q in home.gates: if (q.outer as Vector2).distance_to(far) < (g.outer as Vector2).distance_to(far): g = q
		r.append_array([g.inner, g.outer] if _in(a) else [g.outer, g.inner])
	r.append_array(tail); var o: Array = []
	for k in r.size() - 1:                                     # not straight through the pen, nor through the village
		var p: Vector2 = r[k]; var q: Vector2 = r[k + 1]; var ins := _in(p) and _in(q); var out := not _in(p) and not _in(q); var rad := Homestead.PEN + 1.6 if ins else Homestead.R + 3.0
		if (ins and not _penned(p) and not _penned(q) or out) and Geometry2D.get_closest_point_to_segment(centre, p, q).distance_to(centre) < rad:
			var a0 := (p - centre).angle(); var da := angle_difference(a0, (q - centre).angle()); var n := int(absf(da) / 0.45)
			for j in range(1, n + 1): var an := a0 + da * j / (n + 1.0); o.append(home.on(an, Homestead.PEN + (9.5 if absf(angle_difference(an, home._main + 1.7)) < 0.6 else 3.4) if ins else Homestead.R + 6.0))
		o.append(q)
	return o
func _put(d: Dictionary) -> void:
	var p: Vector2 = d.goal; d.at = p; d.path = []; d.v = 0.0; d.fresh = false; var n: Person = d.n; n.position = home.v3(p); var f: Vector2 = (d.face as Vector2) - p; if f.length() > 0.1: n.rotation.y = atan2(-f.x, -f.y)
	d.there = true; n.pace = 0.0; _show(d, d.act, d.thing); n.visible = not d.inside
func _show(d: Dictionary, a: String, t: String) -> void:
	if d.thing_now != t: d.thing_now = t; d.n.hold(t)
	if d.act_now != a: d.act_now = a; d.n.act(a)
func _walk(d: Dictionary, dt: float) -> void:
	var n: Person = d.n; var p: Vector2 = d.at; var goal: Vector2 = d.goal; d.wait -= dt
	if d.inside and p.distance_to(goal) < 0.9: n.visible = false; d.there = true; return
	if p.distance_to(goal) < 0.45:
		d.there = true; d.v = 0.0; n.pace = 0.0; var f: Vector2 = (d.face as Vector2) - p; if f.length() > 0.2: n.rotation.y = lerp_angle(n.rotation.y, atan2(-f.x, -f.y), 1.0 - exp(-5.0 * dt))
		_show(d, d.act, d.thing); return
	if not n.visible: n.visible = true
	d.there = false; if d.fresh or (d.path as Array).is_empty(): d.path = _route(p, goal); d.fresh = false
	d.path[-1] = goal
	var to: Vector2 = d.path[0]; if p.distance_to(to) < (0.4 if d.path.size() == 1 else 1.3): d.path.pop_front(); return
	var left := p.distance_to(goal); var top := 4.6 if d.run else 1.4 if left < 3.0 or not d.herds else 2.2; var w := (to - p).normalized(); w = (w + world.avoid(p, w, d.v) * 0.8).normalized(); d.v = move_toward(d.v, top * clampf(left * 0.9, 0.35, 1.0), dt * 4.0)
	var q: Vector2 = p + w * (d.v as float) * dt; d.stuck = d.stuck + dt if q.distance_to(to) > p.distance_to(to) - (d.v as float) * dt * 0.25 else 0.0
	if d.stuck > 4.0: d.stuck = 0.0; if d.path.size() > 1: d.path.pop_front()
	d.at = _apart(q); n.position = home.v3(d.at); n.rotation.y = lerp_angle(n.rotation.y, atan2(-w.x, -w.y), 1.0 - exp(-7.0 * dt)); n.pace = d.v; _show(d, "run" if d.v > 2.4 else "herd" if d.herds else "walk", d.thing)
# ------------------------------------------------ the lion
func _p(l: Lion) -> Vector2: return Vector2(l.position.x, l.position.z)
func _all() -> Array:
	var a: Array = lions.duplicate(); if lion and not a.has(lion): a.append(lion)
	return a.filter(func(l: Lion) -> bool: return is_instance_valid(l) and l.is_inside_tree())
func _has_cow(l: Lion) -> bool:
	if herd == null or l.hunt == null: return false
	return l.hunt.prey != null and l.hunt.state != Hunt.NONE and l.hunt.state != Hunt.DRINK and l.hunt.prey.herd == herd or herd.members.any(func(m: Prey) -> bool: return m.state == Prey.DEAD and m.dead_for < 200.0 and m.position.distance_to(l.position) < 5.0)
## Metres to what the people care for: their fence and their cattle.
func _off(p: Vector2) -> float: var d := maxf(p.distance_to(centre) - Homestead.R, 0.0); return minf(d, p.distance_to(herd.centre) - 6.0) if _out() else d
## From how far people make a lion out: tall and moving in the open, or belly down in the grass.
func _eye(l: Lion) -> float:
	var e := 80.0
	if l.pose > 0: e = 40.0
	elif l.rig.stalk > 0.5: e = lerpf(38.0, 17.0, world.cover(l.position.x, l.position.z))
	elif l.speed > 6.0: e = 105.0
	return e * lerpf(0.27, 1.0, Savanna.daylight) * (1.0 + 0.3 * wary)
func _watch(dt: float) -> void:
	var worst: Lion = null; var most := 0.0; var fear := herd != null and herd.members.any(func(m: Prey) -> bool: return m.state in [Prey.FLEE, Prey.HELD])
	for l: Lion in _all():
		var p := _p(l); var off := _off(p); if off > LEAVE or l.cub or Lion.away and l.side == 0: continue
		var d := INF
		for w in folk: if w.n.visible: d = minf(d, (w.at as Vector2).distance_to(p))
		var see := _eye(l) * (1.7 if fear else 1.0); var q := 1.0 - d / see; if _has_cow(l): q = maxf(q, 0.5)
		if l == foe: q = maxf(q, 0.05)                              # who has been seen once is not lost again so soon
		if q > most: most = q; worst = l
	if state == CALM:
		_notice = _notice + dt * lerpf(0.35, 2.5, most) if worst else maxf(_notice - dt * 0.15, 0.0); if _notice < 1.0: return
		state = SEEN; foe = worst; _press = 0.0; _warn = 0.0; _gone = 0.0; _say("The herders have seen you" if _out() and _p(foe).distance_to(herd.centre) < _p(foe).distance_to(centre) else "The village has seen you"); return
	if worst == null or not is_instance_valid(foe):
		_gone += dt; if _gone > 3.0: _stand_down()
		return
	_gone = 0.0; if worst != foe and (not is_instance_valid(foe) or _off(_p(foe)) > LEAVE or _has_cow(worst)): foe = worst
	var took := _has_cow(foe); if took and not _took: wary = minf(wary + 0.25, 1.0)
	_took = took; _press = minf(_press, 9.0); var close := _off(_p(foe)) < (24.0 if _out() and _p(foe).distance_to(herd.centre) < 70.0 else 6.0); var hunts := foe == lion and folk.any(func(d: Dictionary) -> bool: return d.scared > 0.0); _press = _press + dt * (4.0 if took else 2.0 if fear or hunts else 1.0) if took or close and (hunts or not _leaving(foe)) else maxf(_press - dt * 0.7, 0.0)
	if state == SEEN and _press > 5.0: state = SPEARS; _warn = 0.0
	elif state == SPEARS and _press <= 0.0 and _off(_p(foe)) > 45.0: state = SEEN
func _stand_down() -> void:
	state = CALM; foe = null; _notice = 0.0; _took = false
	for d in folk: d.path = []; d.wait = 0.0; d.spears = 2; d.n.look_away(); d.turn = -1
func _leaving(l: Lion) -> bool:
	if l.speed < 1.4: return false
	var to := (_p(l) - (herd.centre if _out() and _p(l).distance_to(herd.centre) < _p(l).distance_to(centre) else centre)).normalized(); return Vector2(-sin(l.heading), -cos(l.heading)).dot(to) > 0.25
func _say(t: String) -> void: var now := Time.get_ticks_msec() / 1000.0; if foe == lion and now - _said > 45.0: _said = now; note.emit(t)
## He runs at someone, or roars beside them: those without a spear run, screaming. Nobody is hurt.
func _frighten(d: Dictionary) -> void:
	if d.scared <= 0.0: cried.emit(d.n, FOLK[d.i] in ["woman", "old_woman", "girl", "boy"], false)
	d.scared = 2.2 if d.i in MORANI else 8.0; _notice = 1.0
func _fears(dt: float) -> void:
	for d in folk:
		if d.scared > 0.0: d.scared -= dt
		if not d.n.visible: continue
		if lion.rushing(d.at, 11.0 if d.i in MORANI else 38.0): _frighten(d)      # the young men stand until he is almost on them
	Lion.runners.village = folk.filter(func(d: Dictionary) -> bool: return d.scared > 0.0 and d.n.visible).map(func(d: Dictionary) -> Vector2: return d.at)
func roar_heard(from: Vector3) -> void:
	if not _awake: return
	for d in folk: if d.n.visible and not d.i in MORANI and (d.at as Vector2).distance_to(Vector2(from.x, from.z)) < 55.0: _frighten(d)
## They leap out of his way: he never runs through anybody.
func _apart(p: Vector2) -> Vector2:
	var v := p - _p(lion); var r := 1.5 * lion.size; if lion.cub or v.length() > r or absf(lion.position.y - home.v3(p).y) > 2.0: return p
	var f := Vector2(-sin(lion.heading), -cos(lion.heading)); var out := f.orthogonal() * (1.0 if v.dot(f.orthogonal()) >= 0.0 else -1.0); return p.lerp(_p(lion) + (v.normalized() * 0.3 + out).normalized() * r, 0.35)
func _run_off(d: Dictionary) -> bool:
	if d.scared <= 0.0: return false
	var p: Vector2 = d.at; var from := p - _p(lion)
	if d.i in MORANI: _go(d, home._clear(p + from.normalized().rotated((d.i - 4) * 0.4) * 11.0), _p(lion), "stand", "spear" if d.spears > 0 else "stick"); d.herds = false; d.run = true; return true
	if p.distance_to(centre) < Homestead.R + 70.0 and (_in(p) or from.dot(centre - p) > -8.0 * from.length()): _sleep(d)      # home, unless he stands in between
	else:
		var to := p + from.normalized().rotated((d.i - 1) * 0.35) * 30.0; if d.there or d.fresh or (d.goal as Vector2).distance_to(p) < 9.0 or not d.run: _go(d, home._clear(to), to + from, "stand", "stick")
	d.herds = false; d.run = true; return true
## Who answers, and where he stands: between the lion and what he looks after, together with the others.
func _answer(d: Dictionary) -> bool:
	if state == CALM or not is_instance_valid(foe): return false
	var i: int = d.i; var p := _p(foe); var at_herd := _out() and p.distance_to(herd.centre) < p.distance_to(centre) - 20.0; var night := Savanna.daylight < 0.35
	var armed := i in MORANI and (state == SPEARS or not at_herd and i in [3, 4]); var men := armed or i in HERDERS and (at_herd or not _out() and not night and i < 2)
	if not men:
		if FOLK[i] in ["elder", "man", "moran"] and not night: return _off(p) < 60.0 and _look(d, p)
		if at_herd and p.distance_to(centre) > Homestead.R + 60.0: return false
		_sleep(d); d.run = p.distance_to(d.at) < 60.0; return true
	var base := herd.centre if at_herd else centre; var line := (base - p).normalized(); if line == Vector2.ZERO: line = Vector2.RIGHT
	if not at_herd and _in(p): line = ((d.at as Vector2) - p).normalized()
	var stay := 17.0 if state == SPEARS else 25.0; var k := (MORANI.find(i) if armed else i + 5) - 2; var spot := p + line * stay + line.orthogonal() * (k * 2.1)
	if home.shut > 0.5 or not at_herd and _in(d.at) and home.gates[0].at.distance_to(spot) > 30.0: spot = centre + (spot - centre).limit_length(Homestead.R - 4.0)
	if _in(spot) and spot.distance_to(centre) < Homestead.PEN + 2.5: spot = centre + (spot - centre).normalized() * (Homestead.PEN + 3.5)
	if _off(spot) > 45.0: spot = d.at
	if (d.goal as Vector2).distance_to(spot) > 3.5 or d.inside: d.goal = spot; d.path = []; d.fresh = true; d.inside = false
	var dist := p.distance_to(d.at); d.face = p; d.herds = true; d.thing = "spear" if armed and d.spears > 0 else "stick"; d.act = "shout"; d.run = dist < 11.0 or armed and dist > 32.0 or (d.at as Vector2).distance_to(spot) > 14.0
	if dist < 40.0: d.n.look_at_point(foe.position + Vector3.UP * 0.8)
	if d.aim > 0.0: d.act = "throw"
	return true
func _look(d: Dictionary, p: Vector2) -> bool:
	if d.there and not d.inside: d.face = p; d.act = "stand"; d.n.look_at_point(foe.position + Vector3.UP); return true
	return false
func _spears(dt: float) -> void:
	for d in folk: d.aim -= dt
	if state != SPEARS or not is_instance_valid(foe): return
	var p := _p(foe); var ready := folk.filter(func(d: Dictionary) -> bool: return d.i in MORANI and d.n.visible and d.thing_now == "spear" and (d.at as Vector2).distance_to(p) < REACH and d.v < 1.0)
	if ready.is_empty(): return
	if _warn == 0.0: _said = -1000.0; _say("They raise their spears. Go.")
	_warn += dt; if _leaving(foe): _pause = maxf(_pause, 1.5)
	_pause -= dt; if _warn < WARNING or _pause > 0.0: return
	var d: Dictionary = ready.filter(func(q: Dictionary) -> bool: return q.spears > 0 and q.aim <= 0.0).pick_random() if ready.any(func(q: Dictionary) -> bool: return q.spears > 0 and q.aim <= 0.0) else {}
	if d.is_empty(): return
	_pause = randf_range(3.0, 5.5); d.aim = 1.3; d.act = "throw"; d.act_now = "throw"; d.n.act("throw", 0.15)
func _thrown(from: Transform3D, d: Dictionary) -> void:
	if not is_instance_valid(foe) or d.spears <= 0: return
	d.spears -= 1; d.thing_now = "-"; if d.spears <= 0: d.thing = "stick"
	var o := from.origin; var to := foe.position + Vector3.UP * 0.55 * foe.size; var dist := o.distance_to(to); var t := dist / 19.0
	to += Vector3(foe.velocity.x, 0, foe.velocity.z) * t * 0.45 + Vector3(randfn(0.0, 1.0), 0, randfn(0.0, 1.0)) * (0.25 + dist * 0.032); var n := MeshInstance3D.new(); n.mesh = _spear; n.visibility_range_end = 120.0; add_child(n); n.global_position = o
	_fly.append({n = n, v = (to - o) / t + Vector3.UP * 4.9 * t, age = 0.0, stuck = false}); _aim_along(n, _fly[-1].v)
func _aim_along(n: Node3D, v: Vector3) -> void: n.global_basis = Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT)
func _flight(dt: float) -> void:
	for s in _fly.duplicate():
		var n: MeshInstance3D = s.n; s.age += dt
		if s.stuck:
			if s.age > 90.0 and (herd == null or not herd.on_screen(n.global_position)): n.queue_free(); _fly.erase(s)
		else:
			s.v += Vector3.DOWN * 9.8 * dt; n.global_position += (s.v as Vector3) * dt; _aim_along(n, s.v); var at := n.global_position
			for l: Lion in _all():
				var o := at - l.position; if o.y > -0.1 and o.y < 1.25 * l.size and Vector2(o.x, o.z).length() < 0.75 * l.size and not l.cub: l.struck((s.v as Vector3).normalized() * 2.4, randf_range(0.10, 0.16), "a spear"); s.stuck = true; n.global_position = Vector3(at.x, world.ground(at.x, at.z) + 0.05, at.z) + n.global_basis.x * 0.6; n.global_basis = Basis(Vector3.UP, randf() * TAU); break
			if not s.stuck and at.y < world.ground(at.x, at.z) + 0.55: s.stuck = true; s.v.y = minf(s.v.y, -9.0); _aim_along(n, s.v); n.global_position.y = world.ground(at.x, at.z) + 0.62; get_tree().call_group("dust", "puff", Vector3(at.x, world.ground(at.x, at.z) + 0.05, at.z), 0.5)
## The long blade in front (-Z), a short wooden grip, the iron spike behind.
func _make_spear() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(z0: float, z1: float, r0: Vector2, r1: Vector2, c: Color) -> void:
		for i in 6:
			var a := Vector2.from_angle(TAU * i / 6.0); var b := Vector2.from_angle(TAU * (i + 1) / 6.0); var q := [Vector3(a.x * r0.x, a.y * r0.y, z0), Vector3(b.x * r0.x, b.y * r0.y, z0), Vector3(a.x * r1.x, a.y * r1.y, z1), Vector3(b.x * r1.x, b.y * r1.y, z1)]
			for k: int in [0, 1, 2, 1, 3, 2]: st.set_color(c); st.set_normal(Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0).normalized()); st.set_uv(Vector2(0 if c.r > c.b * 1.2 else 2, 0)); st.add_vertex(q[k])
	var iron := Color(0.50, 0.51, 0.53); add.call(-1.05, -0.95, Vector2(0.001, 0.001), Vector2(0.024, 0.005), iron); add.call(-0.95, -0.28, Vector2(0.024, 0.005), Vector2(0.018, 0.006), iron); add.call(-0.28, -0.18, Vector2(0.018, 0.006), Vector2(0.010, 0.010), iron); add.call(-0.18, 0.25, Vector2(0.013, 0.013), Vector2(0.013, 0.013), Color(0.30, 0.18, 0.11)); add.call(0.25, 0.95, Vector2(0.009, 0.009), Vector2(0.004, 0.004), iron)
	var m := st.commit(); m.surface_set_material(0, home._mats.prop); return m
# ------------------------------------------------
func _process(_dt: float) -> void: if _awake and home: home.flicker()
func _physics_process(dt: float) -> void:
	if folk.is_empty() or lion == null: return
	_tick += dt; var slow := _tick > 0.2; var me := Vector2(Herd.eye.global_position.x, Herd.eye.global_position.z) if Lion.away and Herd.eye else _p(lion); var far := minf(me.distance_to(centre) - Homestead.R, me.distance_to(herd.centre) if herd else INF) > 400.0
	if slow:
		if absf(angle_difference(_hour * TAU / 24.0, day.hour * TAU / 24.0)) > 0.10: forget()
		_hour = day.hour; home.burn(day.hour); wary = maxf(wary - _tick * 0.0001, 0.0)
	if far:
		if _awake:
			_awake = false
			for d in folk: d.n.visible = false; d.n.process_mode = Node.PROCESS_MODE_DISABLED
		if slow: _tick = 0.0; home.close(_want_shut())
		return
	if not _awake:
		_awake = true
		for d in folk: d.n.process_mode = Node.PROCESS_MODE_INHERIT
		forget()
	_beat += dt * 1.12; _dance += dt; var step := _tick; if slow: _tick = 0.0; _fears(step); _watch(step)
	var want := _want_shut(); if home.shut != want: home.close(move_toward(home.shut, want, dt / 9.0))
	var cam := get_viewport().get_camera_3d(); var eye := cam.global_position if cam else lion.position
	for d in folk:
		var n: Person = d.n
		if slow:
			d.herds = false
			if not _run_off(d) and not _answer(d): _daily(d)
		n.beat = _beat; var gap := n.position.distance_to(eye)
		if gap > 130.0 and (d.at as Vector2).distance_to(d.goal) > 30.0 and slow and not d.run and herd and not herd.on_screen(n.position): _put(d); continue
		if gap > 200.0 and Engine.get_physics_frames() % 4 != d.i % 4: continue
		if (d.at as Vector2).distance_to(me) < 1.4: d.at = _apart(d.at); n.position = home.v3(d.at)
		_walk(d, dt * (4.0 if gap > 200.0 else 1.0)); if n.visible and gap > 330.0: n.visible = false
	_spears(dt); _flight(dt)
