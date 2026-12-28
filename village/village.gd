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
var folk: Array[Dictionary] = []; var state := CALM; var foe: Node3D      # a lion, or a hyena
signal called(line: String); signal saved(kind: String)
var raid: Raid; var _truce := 0.0; var _next_raid := -1.0; var spears: Spears
var _hour := -1.0; var _awake := false; var _tick := 0.0; var _notice := 0.0; var _press := 0.0; var _warn := 0.0; var _gone := 0.0; var _pause := 0.0; var _said := -1000.0; var _beat := 0.0; var _dance := 0.0; var _took := false
func _ready() -> void: add_to_group("people")
func build() -> void:
	home = Homestead.new(); home.world = world; home.centre = centre; home.graze = graze; add_child(home); await home.build(); _lead()
	for i in FOLK.size():
		var p := Person.make(FOLK[i], 400 + i * 7); add_child(p); p.visible = false; folk.append({n = p, i = i, goal = _house(i).door, at = Vector2.ZERO, face = centre, act = "stand", thing = "", run = false, inside = true, path = [], v = 0.0, herds = false, fresh = true, there = true, aim = 0.0, spears = 2, jog = false, stuck = 0.0, wait = 0.0, turn = 0, act_now = "", thing_now = "-", scared = 0.0})
		p.released.connect(_thrown.bind(folk[-1])); await world._breathe()
	spears = Spears.new(); spears.world = world; add_child(spears); forget()
	spears.landed.connect(func(_at: Vector3, who: Node3D) -> void: if who == lion: News.once("hit", "village", 0.2))
	lion.hunt.felled.connect(func(m: Prey, lead: bool) -> void: if lead and m.kind != "cattle" and _awake and m.p2().distance_to(centre) < 240.0: News.once("hunted", "village", 0.4))
func _lead() -> void:
	if home == null or herd == null or home.trail.is_empty(): return
	if herd is Cattle and not (herd as Cattle).bought.is_connected(_bought): (herd as Cattle).bought.connect(_bought)
	if herd is Cattle: var c := herd as Cattle; c.day = day; c.pen = Homestead.PEN; c.follow(home.trail, home.trail_gate, Vector3(centre.x, centre.y, Homestead.R), Homestead.PEN - 3.0)
func _bought(n: int) -> void: News.once("newcows", "village", 0.5, {n = n}); if n > 1 and _awake: note.emit("New cattle have come to the village")
func to_dict() -> Dictionary: return {beasts = _next_raid, party = _next_party, due = _due, called = _name}
func from_dict(d: Dictionary) -> void:
	_next_raid = d.get("beasts", -1.0); _next_party = d.get("party", -1.0); _due = d.get("due", -1.0); _name = d.get("called", ""); _trace.clear(); _feel(true); forget()
	if herd: for m in herd.members: if not m.alive(): m.set_meta("mourned", true)
## A saved game is put back, or months go by.
func forget() -> void:
	state = CALM; foe = null; _notice = 0.0; _press = 0.0; _warn = 0.0
	_end_raid(); _truce = 0.0; if folk.is_empty(): return
	spears.clear(); _visit = {}; _meet = {}; party = {}; _snoop = 0.0; _calm_by = 0.0
	_hour = day.hour; home.close(_want_shut()); home.burn(day.hour)
	for d in folk: d.spears = 2; d.scared = 0.0; d.wait = 0.0; d.aim = 0.0; d.turn = -1; d.herds = false; _daily(d); _put(d)
# ------------------------------------------------ the day
func _out() -> bool: return herd is Cattle and herd.alive() > 0 and not (herd as Cattle).at_home()
func _want_shut() -> float: var h := day.hour; return 0.0 if _out() or h > 6.0 and h < 18.6 else 1.0
func _go(d: Dictionary, at: Vector2, face: Vector2, act: String, thing := "", inside := false) -> void:
	if (d.goal as Vector2).distance_to(at) > 0.6 or d.inside != inside: d.goal = at; d.path = []; d.fresh = true
	d.face = face; d.act = act; d.thing = thing; d.inside = inside; d.run = false; d.jog = false
func _house(i: int) -> Dictionary: return home.houses[i % home.houses.size()]
func _sleep(d: Dictionary) -> void: var h: Dictionary = _house(d.i); _go(d, h.door, h.at, "stand", "", true)
func _round_fire(d: Dictionary, r: float, k: float) -> Vector2: return home.fire + Vector2.from_angle(d.i * 0.9 + k) * r
## Where somebody belongs at this hour.
func _daily(d: Dictionary) -> void:
	var h := day.hour; var i: int = d.i; var out := _out(); var night := h >= 20.4 or h < 5.5; var who: String = FOLK[i]
	if on_tracks(i): _tracking(d); return
	if i in HERDERS and out: _herding(d); return
	if Weather.rain > 0.28: _sleep(d); return      # everybody goes in until it stops
	if not _visit.is_empty() and i in MOURNERS: _mourn(d); return
	if not _meet.is_empty() and _council(d): return
	if i in ESCORT and out and mood >= WARY: _escort(d); return
	if night:
		if mood >= WARY and i == 5 or mood >= ANGRY and i in [3, 6]: _night_watch(d)
		elif i == 3: _go(d, _round_fire(d, 1.9, 0.0), home.fire, "sit", "spear")
		elif i == 4: _go(d, home.pen_out + Vector2(2.2, 0).rotated(home._main + 1.57), home.on(home._main, 60.0), "lean" if int(h * 3.0) % 3 else "stand", "spear")
		else: _sleep(d)
		return
	if h > 16.5 and h < 18.45 and not grieving() and _dancing(d): return
	if h > 18.6:
		if who in ["woman"] and h < 19.3 and not out and herd and herd.alive() > 0: _milk(d); return
		if who in ["girl", "boy"] and h > 19.6 or i == 12: _sleep(d); return
		_go(d, _round_fire(d, 2.6 + (i % 3) * 0.7, 0.4), home.fire, "sit" if i % 3 else "talk", "stick" if who == "elder" else ""); return
	match who:
		"woman":
			var own: Dictionary = _house(i - 9); var b := Vector2(sin(own.yaw), cos(own.yaw)); var s := Vector2(b.y, -b.x)
			if h < 7.0 and not out and herd and herd.alive() > 0: _milk(d)
			elif (h < 9.5 or h > 15.6) and mood < ANGRY: _carry(d, own.door)      # nobody walks to the water alone while he is about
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
		var back := c.homeward; var a := c.along - 6.0 if (i == 0) == back else c.along + n * c.GAP + 5.0 if i == 0 or back else c.along + (-4.0 if i == 1 else n * 0.5 * c.GAP); a = clampf(a, 0.0, c._long); var q := c.on_trail(a); var f := (c.on_trail(a + 1.0) - c.on_trail(a - 1.0)).normalized() * (-1.0 if back else 1.0)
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
	var left := p.distance_to(goal); var top := 4.6 if d.run else 3.4 if d.jog else 1.4 if left < 3.0 or not d.herds else 2.2; var w := (to - p).normalized(); w = (w + world.avoid(p, w, d.v) * 0.8).normalized(); d.v = move_toward(d.v, top * clampf(left * 0.9, 0.35, 1.0), dt * 4.0)
	var q: Vector2 = p + w * (d.v as float) * dt; d.stuck = d.stuck + dt if q.distance_to(to) > p.distance_to(to) - (d.v as float) * dt * 0.25 else 0.0
	if d.stuck > 4.0: d.stuck = 0.0; if d.path.size() > 1: d.path.pop_front()
	d.at = _apart(q); n.position = home.v3(d.at); n.rotation.y = lerp_angle(n.rotation.y, atan2(-w.x, -w.y), 1.0 - exp(-7.0 * dt)); n.pace = d.v; _show(d, "run" if d.v > 2.4 else "herd" if d.herds else "walk", d.thing)
# ------------------------------------------------ the lion
func _p(l: Node3D) -> Vector2: return Vector2(l.position.x, l.position.z)
func _all() -> Array:
	var a: Array = lions.duplicate(); if lion and not a.has(lion): a.append(lion)
	return a.filter(func(l: Lion) -> bool: return is_instance_valid(l) and l.is_inside_tree())
func _has_cow(l: Lion) -> bool:
	if herd == null or l.hunt == null: return false
	return l.hunt.prey != null and l.hunt.state != Hunt.NONE and l.hunt.state != Hunt.DRINK and l.hunt.prey.herd == herd or herd.members.any(func(m: Prey) -> bool: return m.state == Prey.DEAD and m.dead_for < 200.0 and m.position.distance_to(l.position) < 5.0)
## Metres to what the people care for: their fence and their cattle.
func _off(p: Vector2) -> float:
	var d := maxf(p.distance_to(centre) - Homestead.R, 0.0); if _out(): d = minf(d, p.distance_to(herd.centre) - 6.0)
	if not party.is_empty(): d = minf(d, p.distance_to(_party_at()) - 6.0)
	if not _visit.is_empty() and _visit.on: d = minf(d, p.distance_to(_visit.at) - 6.0)
	return d
## From how far people make a lion out: tall and moving in the open, or belly down in the grass.
func _eye(l: Lion) -> float:
	var e := 80.0
	if l.pose > 0: e = 40.0
	elif l.rig.stalk > 0.5: e = lerpf(38.0, 17.0, world.cover(l.position.x, l.position.z))
	elif l.speed > 6.0: e = 105.0
	return e * lerpf(0.27, 1.0, Savanna.daylight) * (1.0 + 0.3 * wary)
# ------------------------------------------------ hyenas in the night
func raid_ready() -> bool: return _awake and state == CALM
func raid_people() -> Array: return []                         # everybody is behind the thorn fence; the young men come out to them
func raid_open(_f: Dictionary) -> bool: return false
func raid_caught(_f: Dictionary) -> void: pass
func raid_killed(_f: Dictionary) -> void: pass
func raid_on() -> void: state = SPEARS; _warn = 0.01; _pause = 9.0; _press = 9.0; _gone = 0.0; for d in folk: d.spears = 2; called.emit("ma_fisi")
func _end_raid() -> void: if raid: raid.clear(); raid = null
func _beasts(dt: float) -> bool:
	_truce -= dt
	if raid != null:
		raid.step(dt)
		if not raid.over:
			if raid.stage == Raid.CREEP: return false
			foe = raid.nearest(centre); return true
		var r := raid; _end_raid(); _next_raid = day.days + randf_range(2.0, 4.0); if r.stage == Raid.ATTACK: _stand_down()
		if r.by_lion > 0: _truce = 50.0; News.add("saved", "village"); _feel(); saved.emit(r.herd.kind); note.emit("The village is safe. They let you go"); if r.stage == Raid.ATTACK: called.emit("ma_help")
		return true
	if _next_raid < 0.0 or _next_raid > day.days + 6.0: _next_raid = day.days + randf_range(0.6, 2.4)
	var h := day.hour; if state != CALM or day.days < _next_raid or h < 19.2 and h > 4.5 or h > 23.0 or Weather.rain > 0.28 or Lion.away or lion.held or Clan.mobbing(lion): return false
	var off := _p(lion).distance_to(centre); if off < 70.0 or off > 270.0 or randf() > 0.02: return false
	var c := Raid.fetch(get_tree(), centre, 1000.0, Homestead.R + 70.0, lion); if c: beset(c)
	return false
func beset(h: Herd) -> void: raid = Raid.on(h, self, centre, Homestead.R + 26.0, Homestead.R + 5.0); note.emit("Hyenas are after the cattle of the village")
func _watch(dt: float) -> void:
	if _truce > 0.0 and state == CALM and not _has_cow(lion) and not folk.any(func(d: Dictionary) -> bool: return d.scared > 0.0): return
	var worst: Lion = null; var most := 0.0; var fear := herd != null and herd.members.any(func(m: Prey) -> bool: return m.state in [Prey.FLEE, Prey.HELD]); var wild := folk.any(func(q: Dictionary) -> bool: return q.scared > 0.0)
	for l: Lion in _all():
		var p := _p(l); var off := _off(p); if off > LEAVE or l.cub or Lion.away and l.side == 0: continue
		var d := INF
		for w in folk: if w.n.visible: d = minf(d, (w.at as Vector2).distance_to(p))
		if trusted(l) and not wild and not (fear and l.speed > 5.0): continue           # they know this one: only a chase alarms them
		var see := _eye(l) * (1.7 if fear else 1.0); var q := 1.0 - d / see; if _has_cow(l): q = maxf(q, 0.5)
		if l == foe: q = maxf(q, 0.05)                              # who has been seen once is not lost again so soon
		if q > most: most = q; worst = l
	if state == CALM:
		_notice = _notice + dt * lerpf(0.35, 2.5, most) if worst else maxf(_notice - dt * 0.15, 0.0); if _notice < 1.0: return
		state = SEEN; foe = worst; _meet = {}; _press = 0.0; if at_party(_p(foe)): state = SPEARS; _press = 9.0; party.seen = true; _said = -1000.0; called.emit("na_found")
		_warn = 0.0; _gone = 0.0; _say("The herders have seen you" if _out() and _p(foe).distance_to(herd.centre) < _p(foe).distance_to(centre) else "The village has seen you"); return
	if worst == null or not is_instance_valid(foe):
		_gone += dt; if _gone > 3.0: _stand_down()
		return
	_gone = 0.0; if worst != foe and (not is_instance_valid(foe) or _off(_p(foe)) > LEAVE or _has_cow(worst)): foe = worst
	var took := _has_cow(foe); _took = took; _press = minf(_press, 9.0); var close := _off(_p(foe)) < (24.0 if _out() and _p(foe).distance_to(herd.centre) < 70.0 else 6.0); var hunts := foe == lion and folk.any(func(d: Dictionary) -> bool: return d.scared > 0.0); _press = _press + dt * (4.0 if took else 2.0 if fear or hunts else 1.0) if took or close and (hunts or not _leaving(foe)) else maxf(_press - dt * 0.7, 0.0)
	if at_party(_p(foe)):
		party.t += dt; if party.t < 70.0 and folk.any(func(d: Dictionary) -> bool: return d.i in PARTY and d.spears > 0): _press = 9.0
		else: _truce = 25.0; _stand_down(); return      # no spears left, or far enough
	if state == SEEN and _press > (5.0 if mood < ANGRY else 1.5): state = SPEARS; _warn = 0.0
	elif state == SPEARS and _press <= 0.0 and _off(_p(foe)) > 45.0: state = SEEN
func _stand_down() -> void:
	if not party.is_empty() and party.seen: _party_home(true)
	state = CALM; foe = null; _notice = 0.0; _took = false
	for d in folk: d.path = []; d.wait = 0.0; d.spears = 2; d.n.look_away(); d.turn = -1
func _leaving(l: Lion) -> bool:
	if l.speed < 1.4: return false
	var to := (_p(l) - (herd.centre if _out() and _p(l).distance_to(herd.centre) < _p(l).distance_to(centre) else centre)).normalized(); return Vector2(-sin(l.heading), -cos(l.heading)).dot(to) > 0.25
func _say(t: String) -> void: var now := Time.get_ticks_msec() / 1000.0; if foe == lion and now - _said > 45.0: _said = now; note.emit(t)
## He runs at someone, or roars beside them: those without a spear run, screaming. Nobody is hurt.
func _frighten(d: Dictionary) -> void:
	if d.scared <= 0.0: cried.emit(d.n, FOLK[d.i] in ["woman", "old_woman", "girl", "boy"], false)
	if d.scared <= 0.0 and not d.i in MORANI: News.once("scared", "village", 0.12, {who = VOICE_OF.get(FOLK[d.i], "")})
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
	var hunted := at_party(_p(foe)); if hunted and not d.i in PARTY: return false      # that is far from here
	if d.aim > 0.0 and d.act_now == "throw": d.goal = d.at; d.path = []; d.there = true; d.fresh = false; d.face = _p(foe); d.act = "throw"; return true      # both feet on the ground until the spear has left his hand
	var i: int = d.i; var p := _p(foe); var at_herd := _out() and p.distance_to(herd.centre) < p.distance_to(centre) - 20.0; var night := Savanna.daylight < 0.35
	var armed := i in MORANI and (state == SPEARS or not at_herd and i in [3, 4] or at_herd and i in ESCORT and mood >= WARY); var men := armed or i in HERDERS and (at_herd or not _out() and not night and i < 2)
	if not men:
		if FOLK[i] in ["elder", "man", "moran"] and not night: return _off(p) < 60.0 and _look(d, p)
		if at_herd and p.distance_to(centre) > Homestead.R + 60.0: return false
		_sleep(d); d.run = p.distance_to(d.at) < 60.0; return true
	var base := _party_at() if hunted else herd.centre if at_herd else centre; var line := (base - p).normalized(); if line == Vector2.ZERO: line = Vector2.RIGHT
	if not at_herd and _in(p): line = ((d.at as Vector2) - p).normalized()
	var stay := 17.0 if state == SPEARS else 25.0; var k := (MORANI.find(i) if armed else i + 5) - 2; var spot := p + line * stay + line.orthogonal() * (k * 2.1)
	if not hunted and (home.shut > 0.5 or not at_herd and _in(d.at) and home.gates[0].at.distance_to(spot) > 30.0): spot = centre + (spot - centre).limit_length(Homestead.R - 4.0)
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
	var beasts := raid != null; var p := _p(foe); var ready := folk.filter(func(d: Dictionary) -> bool: return d.i in MORANI and d.n.visible and d.thing_now == "spear" and (d.at as Vector2).distance_to(p) < (REACH if not beasts else 34.0) and d.v < (1.0 if not beasts else 4.0))
	if ready.is_empty(): return
	if _warn == 0.0: _said = -1000.0; _say("They raise their spears. Go.")
	_warn += dt * (1.0 if mood < ANGRY or not foe is Lion else 2.0); if foe is Lion and _leaving(foe): _pause = maxf(_pause, 1.5)
	_pause -= dt; if _warn < WARNING or _pause > 0.0: return
	var d: Dictionary = ready.filter(func(q: Dictionary) -> bool: return q.spears > 0 and q.aim <= 0.0).pick_random() if ready.any(func(q: Dictionary) -> bool: return q.spears > 0 and q.aim <= 0.0) else {}
	if d.is_empty(): return
	_pause = randf_range(4.0, 7.0) if beasts else randf_range(3.0, 5.5); if foe == lion and randf() < 0.5: called.emit("ma_mkuki")
	d.aim = 1.3; d.act = "throw"; d.act_now = "throw"; d.n.act("throw", 0.15)
func _thrown(from: Transform3D, d: Dictionary) -> void:
	if not is_instance_valid(foe) or d.spears <= 0: return
	d.spears -= 1; d.thing_now = "-"; if d.spears <= 0: d.thing = "stick"
	spears.fling(from.origin, foe, 1.0 if foe is Lion else 1.6)
# ------------------------------------------------ what they remember, and what they do about it
## How they think of him: a friend, nobody special, a danger, a thief, or somebody to go after.
enum {FRIEND, EASY, WARY, ANGRY, AFTER}
const MOURNERS := [1, 6, 9]; const ESCORT := [5, 6]; const PARTY := [3, 4, 5, 6]; const FARTHEST := 330.0
const VOICE_OF := {woman = "f", old_woman = "o"}
var mood := EASY; var speaker: Node3D       # speaker: who is talking now, the others at a meeting turn to them
var _visit := {}                            # men go and stand by a dead cow: at, end, on (they are there)
var _meet := {}                             # the talk under the tree or by the fire: at, end, on, and told: how much of it was said
var party := {}                             # young men on his tracks: goal, k (place in the trace), t, seen
var _due := -1.0; var _next_party := -1.0   # the day of a loss they have not talked about yet; no going after him before this day
var _trace: Array[Dictionary] = []          # his tracks. Water takes them away, and so does rain
var _snoop := 0.0; var _calm_by := 0.0; var _snooped := false; var _felt := 0.0; var _name := ""; var _wet := false
func trusted(l: Lion) -> bool: return mood == FRIEND and not l.cub and not _has_cow(l) and (_out() or not _penned(_p(l)))
func cows_lost(within := 6.0) -> int: return News.of("cow", "village", within).filter(func(e: Dictionary) -> bool: return e.by != "").size()
func grieving() -> bool: return cows_lost(1.2) > 0 or mood == AFTER or herd != null and herd.alive() == 0
func _feel(quiet := false) -> void:
	if News.all.is_empty(): _name = ""
	var bad := 0.0; for e in News.of("cow", "village"): if e.by != "": bad += 0.30 * pow(0.5, News.age(e) / 5.0)
	var good := 0.65 * News.felt("saved", "village", 12.0) + 0.06 * minf(News.felt("spared", "village", 5.0), 4.0)
	var anger := bad + 0.05 * News.felt("scared", "village", 2.0) + 0.05 * News.felt("tracks", "village", 2.0) - 0.4 * News.felt("chased", "village", 4.0) - good * 0.6; var was := mood
	mood = AFTER if anger >= 0.78 else ANGRY if anger >= 0.5 else WARY if anger >= 0.2 else FRIEND if good - bad * 1.5 >= 0.4 else EASY
	wary = clampf(anger, 0.0, 1.0); var c := herd as Cattle; if c: c.shift = [0.0, 0.0, 0.5, 1.2, 1.6][mood]; c.stay = mood >= ANGRY and cows_lost(1.0) > 0 or c.count <= 3 and cows_lost(1.0) > 0
	if mood == FRIEND and was != FRIEND and _awake and not quiet: note.emit("The village trusts you now")
## Runs all the time, also when he is far away.
func _remember(dt: float) -> void:
	News.now = day.days; _felt -= dt; if _felt <= 0.0: _felt = 3.0; _feel()
	var p := _p(lion); var wet := world.river(p.x, p.y) < 5.0 or Savanna.pool_dist(p) < 1.0
	if Weather.rain > 0.3: _trace.clear()
	elif wet: _wet = true
	elif _trace.is_empty() or (_trace[-1].p as Vector2).distance_to(p) > 9.0:
		_trace.append({p = p, t = day.days, cut = _wet}); _wet = false; if _trace.size() > 140: _trace.pop_front()
	if herd == null: return
	for m in herd.members:
		if m.alive() or m.has_meta("mourned"): continue
		m.set_meta("mourned", true); var by: Lion = null; for l: Lion in _all(): if l.side == 0 and l.position.distance_to(m.position) < 9.0 and (by == null or l == m.carrier or l.position.distance_to(m.position) < by.position.distance_to(m.position)): by = l
		if lion.hunt.prey == m: by = lion
		_lost(m, by)
func _lost(m: Prey, by: Lion) -> void:
	var left := herd.alive(); News.add("cow", "village", {by = "" if by == null else "he" if by.male else "she", at = [m.position.x, m.position.z], night = Savanna.daylight < 0.4, young = m.young, left = left})
	if by == null: return
	_due = day.days; _next_party = -1.0; if party.is_empty(): _visit = {}; _meet = {}
	if left == 0: News.add("gone", "village"); note.emit("The village has no cattle left")
	if _awake: called.emit(["nf_cry", "na_mine", "nb_catch"].pick_random() if left > 0 else "nf_cry")
	_feel()
## When it is quiet again: they go and look, they sit down together, and then they do what they decided.
func _after(dt: float) -> void:
	var t := day.days; var h := day.hour; var light := h > 6.2 and h < 18.6; var p := _p(lion); var off := p.distance_to(centre)
	# he was here, and nobody saw him: they find the prints later
	if off < Homestead.R + 5.0 and not lion.cub: _snoop += dt; if _snoop > 4.0 and not _snooped and mood != FRIEND: _snooped = true; News.once("tracks", "village", 0.4, {inside = false})
	if off < Homestead.PEN + 9.0 and _snooped: var e := News.last("tracks", "village", 0.3); if not e.is_empty(): e.inside = true
	if off > 80.0: _snoop = 0.0; _snooped = false
	if _out() and p.distance_to(herd.centre) < 38.0 and lion.hunt.state == Hunt.NONE and not herd.members.any(func(m: Prey) -> bool: return m.state == Prey.FLEE): _calm_by += dt; if _calm_by > 12.0: _calm_by = -200.0; News.once("spared", "village", 0.5); _feel()
	if not party.is_empty() and (Weather.rain > 0.28 or h > 18.4): _party_home(false)
	if Weather.rain > 0.28: return
	if not _visit.is_empty():
		var there := folk.filter(func(d: Dictionary) -> bool: return d.i in MOURNERS and d.n.visible and (d.at as Vector2).distance_to(_visit.at) < 5.0).size()
		if there >= 2 and not _visit.on: _visit.on = true; _visit.end = t + 0.045; called.emit("nb_body")
		if t > _visit.end or not light: _visit = {}
	elif _due >= 0.0 and _meet.is_empty() and party.is_empty():
		var e := News.last("cow", "village", 1.5); if e.is_empty(): _due = -1.0; return
		var at := Vector2(e.at[0], e.at[1])
		if not e.has("seen") and light and News.age(e) < 0.7 and at.distance_to(centre) < FARTHEST:
			if p.distance_to(at) > 45.0: e.seen = true; _visit = {at = at, end = t + 0.16, on = false}
			elif News.age(e) < 0.12: return                # he is still with it
		if _visit.is_empty() and h > 6.4 and h < 21.0: _due = -1.0; _meet = {at = home.shade if h < 18.2 else home.fire, end = t + 0.16, on = false, told = false}
	if not _meet.is_empty():
		if not _meet.on and folk.filter(func(d: Dictionary) -> bool: return d.n.visible and d.there and (d.at as Vector2).distance_to(_meet.at) < 7.0).size() >= 5: _meet.on = true; _meet.end = t + 0.11
		if t > _meet.end: _meet = {}
	elif mood == AFTER and party.is_empty() and _due < 0.0 and _visit.is_empty() and t >= _next_party and h > 6.6 and h < 16.8: _set_out()
	if not party.is_empty(): _follow(dt)
func meeting() -> bool: return not _meet.is_empty() and _meet.on
func _council(d: Dictionary) -> bool:
	var i: int = d.i; var who: String = FOLK[i]; if who in ["boy", "girl"] or i == 3 or i in HERDERS and _out(): return false
	var at: Vector2 = _meet.at; var a := home._main + i * 1.13; var talks: bool = d.n == speaker
	if who == "elder": _go(d, at + Vector2.from_angle(home._main + 2.4 + i * 0.85) * 1.9, at, "sit", "stick")
	elif who in ["woman", "old_woman"]: _go(d, at + Vector2.from_angle(home._main + 4.4 + i * 0.3) * 5.0, at, "talk" if talks else "listen")
	else: _go(d, at + Vector2.from_angle(a) * 3.5, at, "talk" if talks else "listen", "spear" if i in MORANI and mood >= ANGRY else "stick")
	d.jog = (d.at as Vector2).distance_to(d.goal) > 25.0; return true
func _mourn(d: Dictionary) -> void:
	var at: Vector2 = _visit.at; _go(d, at + Vector2.from_angle(d.i * 1.9 + 0.4) * 2.7, at, "talk" if d.n == speaker else "listen" if d.i % 2 else "stand", "spear" if d.i in MORANI else "stick"); d.jog = (d.at as Vector2).distance_to(at) > 9.0
## Two of the young men go along with the cattle, on the side he came from the last time.
func _escort(d: Dictionary) -> void:
	var c := herd as Cattle; var s := 1.0 if d.i == ESCORT[0] else -1.0; var n := c.members.size() * c.GAP
	if not c.out():
		var a := clampf(c.along + n * (0.75 if s > 0.0 else 0.15), 0.0, c._long); var q := c.on_trail(a); var f := (c.on_trail(a + 1.0) - c.on_trail(a - 1.0)).normalized() * (-1.0 if c.homeward else 1.0); if absf(a - c.gate_at) > 9.0 and a > c.gate_at: q += Vector2(-f.y, f.x) * 4.6 * s
		var was: Vector2 = d.goal; _go(d, q, q + f * 8.0, "stand", "spear"); if was.distance_to(q) < 4.0: d.fresh = false
		d.herds = true; return
	var e := News.last("cow", "village", 9.0); var way := (Vector2(e.at[0], e.at[1]) - c.centre).angle() if not e.is_empty() else 0.0; d.herds = true; var g := c.centre + Vector2.from_angle(way + 0.75 * s + 0.35 * sin(day.hour * 2.0 + s)) * (c.spread + 9.0)
	if (d.goal as Vector2).distance_to(g) > 7.0 or d.thing != "spear": g = home._clear(g); _go(d, g, g * 2.0 - c.centre, "stand", "spear")
## At night with a spear: one round the pen, one at the gate, one by the thin place in the thorns.
func _night_watch(d: Dictionary) -> void:
	if d.i == 5: var a := home._main + 1.9 + int(day.hour * 5.0) * 0.8; var p := home.on(a, Homestead.PEN + 3.6); _go(d, p, home.on(a, 60.0), "stand", "spear")
	elif d.i == 3: _go(d, home.gates[0].inner + Vector2(1.4, 0).rotated(home._main + 1.57), home.gates[0].outer, "stand", "spear")
	else: _go(d, home.on(home._main + 3.2, Homestead.R - 4.5), home.on(home._main + 3.2, 70.0), "stand", "spear")
# ---- on his tracks
func on_tracks(i: int) -> bool: return not party.is_empty() and i in PARTY
func at_party(p: Vector2) -> bool:
	if party.is_empty(): return false
	var d := p.distance_to(_party_at()); return d < p.distance_to(centre) - 15.0 and (not _out() or d < p.distance_to(herd.centre) - 5.0)
func _party_at() -> Vector2: return PARTY.reduce(func(s: Vector2, i: int) -> Vector2: return s + folk[i].at, Vector2.ZERO) / PARTY.size()
func _set_out() -> void:
	var e := News.last("cow", "village", 2.0); _next_party = day.days + 0.9; if e.is_empty() or _trace.is_empty(): return
	var at := Vector2(e.at[0], e.at[1]); var k := -1; var best := 45.0
	for i in _trace.size(): var o: float = (_trace[i].p as Vector2).distance_to(at); if o < best and _trace[i].t >= float(e.day) - 0.02: best = o; k = i
	if k < 0: for i in _trace.size(): if (_trace[i].p as Vector2).distance_to(centre) < FARTHEST - 40.0: k = i; break      # older prints are gone; these are the oldest left
	if k < 0: return
	party = {goal = _trace[k].p, k = k, t = 0.0, seen = false, mark = _trace[k].t}; for i: int in PARTY: folk[i].spears = 2
	called.emit("na_go"); note.emit("The young men take their spears and follow your tracks")
func _follow(_dt: float) -> void:
	var c := _party_at(); if c.distance_to(centre) > FARTHEST + 20.0: _party_home(false); return
	if folk[PARTY[0]].at.distance_to(party.goal) > 6.0 and c.distance_to(party.goal) > 6.0: return
	var k := -1; for i in _trace.size(): if _trace[i].t > float(party.mark) + 1e-7:
		if _trace[i].cut: break                                  # here he went into the water
		if (_trace[i].p as Vector2).distance_to(party.goal) < 26.0: k = i
		elif k >= 0: break
	if k < 0 or (_trace[k].p as Vector2).distance_to(centre) > FARTHEST: _party_home(false); return
	party.goal = _trace[k].p; party.mark = _trace[k].t; if randf() < 0.12: called.emit("na_fresh")
func _party_home(met: bool) -> void:
	party = {}; _next_party = day.days + (1.6 if met else 0.8); News.add("chased" if met else "lost", "village"); _feel(); called.emit("na_ran" if met else "na_lost"); note.emit("The warriors turn back" if met else "They have lost your tracks")
func _tracking(d: Dictionary) -> void:
	var g: Vector2 = party.goal; var a: Vector2 = d.at; var w := (g - a).normalized(); var side := (PARTY.find(d.i) - 1.5) * 2.0
	_go(d, home._clear(g + Vector2(-w.y, w.x) * side), g + w * 8.0, "stand", "spear"); d.jog = true
## A lion they trust: they stop and look, and nobody shouts.
func _greet(d: Dictionary) -> bool:
	if mood != FRIEND or state != CALM or Lion.away or lion.cub or not d.n.visible: return false
	var p := _p(lion); if p.distance_to(d.at) > 26.0 or lion.speed > 6.0:
		if d.get("eyes", false): d.eyes = false; d.n.look_away()
		return false
	if not d.there or d.inside: return false
	d.eyes = true; d.face = p; d.act = "stand" if d.act != "sit" else "sit"; d.goal = d.at; d.path = []; d.n.look_at_point(lion.position + Vector3.UP * 0.9); return true
## They have a name for him, once he has done enough.
func named() -> String: return "Rafiki" if mood == FRIEND else "Mwizi" if cows_lost(20.0) >= 3 and mood >= WARY else ""
func names_him(n: String) -> void: if _name != n: _name = n; note.emit("In the village they call you Rafiki, the friend" if n == "Rafiki" else "In the village they call you Mwizi, the thief")

# ------------------------------------------------
func _process(_dt: float) -> void: if _awake and home: home.flicker()
func _physics_process(dt: float) -> void:
	if folk.is_empty() or lion == null: return
	_tick += dt; var slow := _tick > 0.2; var me := Vector2(Herd.eye.global_position.x, Herd.eye.global_position.z) if Lion.away and Herd.eye else _p(lion); var far := minf(me.distance_to(centre) - Homestead.R, me.distance_to(herd.centre) if herd else INF) > 400.0
	if slow:
		if absf(angle_difference(_hour * TAU / 24.0, day.hour * TAU / 24.0)) > 0.10: forget()
		_hour = day.hour; home.burn(day.hour); _remember(_tick)
	if far:
		if _awake:
			_awake = false
			_end_raid(); state = CALM; for d in folk: d.n.visible = false; d.n.process_mode = Node.PROCESS_MODE_DISABLED
		if slow: _tick = 0.0; home.close(_want_shut())
		return
	if not _awake:
		_awake = true
		for d in folk: d.n.process_mode = Node.PROCESS_MODE_INHERIT
		forget()
	_beat += dt * 1.12; _dance += dt; var step := _tick; if slow: _tick = 0.0; _fears(step); if not _beasts(step): _watch(step); if state == CALM and raid == null: _after(step)
	var want := _want_shut(); if home.shut != want: home.close(move_toward(home.shut, want, dt / 9.0))
	var cam := get_viewport().get_camera_3d(); var eye := cam.global_position if cam else lion.position
	for d in folk:
		var n: Person = d.n
		if slow:
			d.herds = false
			if not _run_off(d) and not _answer(d) and not _greet(d): _daily(d)
		n.beat = _beat; var gap := n.position.distance_to(eye)
		if gap > 130.0 and not on_tracks(d.i) and (d.at as Vector2).distance_to(d.goal) > 30.0 and slow and not d.run and herd and not herd.on_screen(n.position): _put(d); continue
		if gap > 200.0 and Engine.get_physics_frames() % 4 != d.i % 4: continue
		if (d.at as Vector2).distance_to(me) < 1.4: d.at = _apart(d.at); n.position = home.v3(d.at)
		_walk(d, dt * (4.0 if gap > 200.0 else 1.0)); if n.visible and gap > 330.0: n.visible = false
	_spears(dt)
