class_name Camp
extends Node3D
## The safari camp near the Vulture Rocks: six guests, a guide and a night watchman, their day, and what they do when a lion comes.
## He can sneak in, take their food, shake the tents and chase them all away. Nobody is ever hurt.
## Each has their own ways of losing their head. Whoever reaches a car drives out through the east gate and to the town, really drives there, and comes back later by the same road.
enum {CALM, UNEASY, SEEN, PANIC, EMPTY}
const CENTRE := Vector2(547.8, -111.8); const OUT := Vector2(0.944, 0.331)
const NEAR := 175.0; const FAR := 210.0      # people are there when he is nearer than this
## Who they are: their body, and the tent they sleep in. The letter is also their voice.
const CAST := {g = ["male_adult_12", 3], l = ["female_adult_01", 0], k = ["male_adult_01", 0], p = ["female_adult_04", 1], n = ["female_adult_17", 1], j = ["male_adult_14", 2], h = ["male_adult_05", 2], w = ["", 3]}
## Their day: until this hour they are there. "T" is their own tent, F0-F5 a chair round the fire, M0-M3 one at the table.
const DAY := {
	g = [[5.8, "T"], [9.4, "cook"], [12.0, "cars"], [13.6, "cook"], [17.4, "F3"], [19.4, "wood"], [22.4, "stand"], [24.0, "T"]],
	l = [[6.8, "T"], [9.6, "M0"], [12.0, "F1"], [15.0, "M0"], [17.6, "view"], [22.2, "F1"], [24.0, "T"]],
	k = [[7.3, "T"], [9.6, "M1"], [12.4, "F2"], [17.6, "M1"], [22.2, "F2"], [24.0, "T"]],
	p = [[6.4, "T"], [9.0, "F3"], [12.0, "wash"], [17.3, "F4"], [19.5, "wash"], [21.9, "F3"], [24.0, "T"]],
	n = [[7.8, "T"], [10.4, "film"], [12.6, "call"], [15.5, "M3"], [18.0, "film"], [22.6, "F5"], [24.0, "T"]],
	j = [[7.0, "T"], [9.4, "F5"], [12.0, "view2"], [14.2, "grill"], [17.4, "F5"], [19.6, "grill"], [22.5, "F4"], [24.0, "T"]],
	h = [[6.1, "T"], [17.8, "M2"], [22.0, "F0"], [24.0, "T"]],
	w = [[6.4, "round"], [18.4, "gate"], [24.0, "round"]]}
## What they do in a fright, and how likely it is, in a hundred. Most run for a car. The guide always does.
const WAYS := {l = {car = 76, foot = 14, faint = 4, tent = 6}, k = {car = 72, statue = 10, foot = 10, faint = 8}, p = {car = 74, tent = 14, foot = 8, faint = 4}, n = {car = 58, film = 32, foot = 7, faint = 3}, j = {car = 62, laps = 24, foot = 10, faint = 4}, h = {car = 66, statue = 16, foot = 10, faint = 8}}
const FAINT := {l = "cl_faint", k = "ck_faint", p = "cp_faint", n = "cn_side", j = "cj_wife", h = "ch_knees"}
const SNIFF := {l = "cl_log", k = "ck_sniff", p = "cp_sunscreen", n = "cn_vegan", j = "cj_garlic", h = "ch_gristle"}
const WAKE := {l = "cl_dream", k = "ck_wake", p = "cp_never", n = "cn_film", j = "cj_alive", h = "ch_howlong"}
const RUN := {l = "cl_runner", k = "ck_help", p = "cp_cruise", n = "cn_shoes", j = "cj_himself", h = "ch_england"}
const BACK := {l = ["cl_gone", "cl_stitch"], k = ["ck_marathon"], p = ["cp_sand"], n = ["cn_bush"], j = ["cj_which", "cj_dignity"], h = ["ch_scream", "ch_carried"], g = ["cg_accountant"]}
const TOWN := 1                                # which gate leads to the town
var world: Savanna; var city: City; var V: Visitors; var day: Daytime; var lion: Lion; var life: Life
var site: CampSite; var cars: Array[SafariCar] = []; var folk: Array[Dictionary] = []
var state := CALM; var raids := 0; var stolen := false      # the food has been taken
signal note(text: String)
signal talk(choices: Array, urgent: bool)      # each choice is a list of lines; the letter in front says who
var _spots := {}; var _places := []; var _here := false; var _tick := 0; var _t := 0.0; var _nerve := 0.0; var _quiet := 0.0; var _in := 0.0; var _sly := false; var _hit: Array[int] = [0, 0, 0, 0]; var _gone_at := -9.0; var _leave: Array[float] = [0.0, 0.0]; var _bite := 0.0; var spears: Spears; var _torch: SpotLight3D
var trip: Array[String] = ["", ""]              # each car: at home, "out" to the town, in "town", "in" again, "back"wards into its place, or on a "tour"
var _plan: Array[String] = ["", ""]; var _due: Array[float] = [0.0, 0.0]; var _toured := -1; var _road := {}; var _ways_in := []; var _ways_back := []; var _start: Array[int] = [0, 0]; var _gate := 0.0; var _gate_at := Vector2.ZERO; var _soon: Array = []
var _shake: AudioStreamPlayer3D; var _zip: AudioStreamPlayer3D; var _clank: AudioStreamPlayer3D; var _crackle: AudioStreamPlayer3D; var _snore: AudioStreamPlayer3D
static func make(who: String) -> Node3D:
	var k := who.substr(5); if k == "w": return Person.make("man", 23)
	return Tourist.make("guide" if k == "g" else who, 40 + k.unicode_at(0), CAST[k][0])
## Hyenas or the leopard come in the evening. The watchman uses his spear, on them and on a lion who will not listen; and a lion who helps is let be for a while.
signal saved(kind: String)                    # he has driven them off
var raid: Raid; var _truce := 0.0; var _next_raid := -1.0; var _met := -1.0; var _lost := {}; var bodies: Array[Dictionary] = []; var _seen_him := false; var _warned := -9.0
func _ready() -> void: add_to_group("camp"); add_to_group("people")
func on(x: float, y: float) -> Vector2: return CENTRE + Vector2(-OUT.y, OUT.x) * x + OUT * y
func build() -> void:
	site = CampSite.new(); site.world = world; site.C = CENTRE; site.out = OUT; add_child(site); await site.build()
	for i in 2:
		var c: SafariCar = SafariCar.new(); c.V = V; c.number = 7 + i; V.add_child(c); cars.append(c); _places.append([on(-6.5, 13.6) if i == 0 else on(6.5, 13.6), atan2(-OUT.x, -OUT.y) + (-0.45 if i == 0 else 0.45)]); await world._breathe()
	V.camp = self; _routes(); spears = Spears.new(); spears.world = world; add_child(spears); spears.landed.connect(func(_at: Vector3, who: Node3D) -> void: if who == lion: thrown_at())
	for i in 6: _spots["F%d" % i] = {at = site.chairs[i].at, yaw = site.chairs[i].yaw, chair = i}
	for i in 4: _spots["M%d" % i] = {at = site.chairs[6 + i].at, yaw = site.chairs[6 + i].yaw, chair = 6 + i}
	for q: Array in [["cook", on(8.6, 7.9), on(8.6, 6.0), ["talk", "stand", "look"], ""], ["grill", on(8.6, 7.9), on(8.6, 6.0), ["talk", "stand", "look"], ""], ["cars", on(-3.6, 12.2), on(-6.5, 13.4), ["stand", "look", "phone"], ""], ["wood", on(1.6, 3.4), on(0, 0), ["stand", "talk", "look"], ""], ["stand", on(-0.4, 3.3), on(0, 0), ["talk", "stand", "talk", "look"], ""], ["view", on(-15.0, 5.0), on(-60, 40), ["binoculars", "binoculars", "point", "stand"], "binoculars"], ["view2", on(3.4, 17.0), on(20, 60), ["photo", "photo", "stand", "point"], "camera"], ["wash", on(14.0, 4.0), on(15.2, 4.1), ["stand", "look", "talk"], ""], ["film", on(-3.4, 6.6), on(-9.0, 14.0), ["photo", "talk", "photo", "phone"], "phone"], ["call", on(-13.6, 9.6), on(-20, 24), ["phone", "phone", "talk"], "phone"], ["gate", on(2.6, 19.5), on(4, 40), ["stand", "lean", "stand"], "spear"]]:
		var d: Vector2 = q[2] - q[1]; _spots[q[0]] = {at = q[1], yaw = atan2(-d.x, -d.y), chair = -1, acts = q[3], thing = q[4]}
	for k: String in CAST: folk.append({id = k, k = 0.0, n = null, p = CENTRE, h = 0.0, spot = "", t = 0.0, wait = 0.0, go = "", dead = false, pace = 0.0, doing = "", inside = -1, car = null, seat = -1, see = 0.0, chair = -1, late = 0.0, up = false, yaw = 0.0, thing = "", i = 0, who = "camp_" + k, hold = "", leg = 0, goal = 0, last = "", way = Vector2.ZERO, down = false, near = 0.0, turn = 0.0, marks = [], told = false, caught = false, spears = 3, aim = 0, next = 0, warn = 0, mark = null})
	_shake = _sound("shake1", 7.0, 140.0); _zip = _sound("zip", 3.0, 60.0); _clank = _sound("coolbox", 6.0, 120.0); _crackle = _sound("campfire", 4.0, 60.0, true); _snore = _sound("snore", 2.4, 45.0, true)
	_torch = SpotLight3D.new(); _torch.light_color = Color(1.0, 0.95, 0.82); _torch.light_energy = 5.0; _torch.spot_range = 22.0; _torch.spot_angle = 17.0; _torch.visible = false; add_child(_torch); _fresh()
func _sound(f: String, near: float, far: float, loop := false) -> AudioStreamPlayer3D:
	var s: AudioStreamWAV = load("res://audio/people/%s.wav" % f); if loop: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer3D.new(); p.stream = s; p.unit_size = near; p.max_distance = far; p.bus = "Animals"; add_child(p); return p

# ---------------------------------------------------------------- what others ask
func _f(k: String) -> Dictionary:
	for f in folk: if f.id == k: return f
	return {}
## Where a voice comes from: the person, the tent they hide in, the car they sit in. Null when they are not here.
func body(k: String) -> Node3D:
	var f := _f(k); if f.is_empty() or not _here: return null
	if f.inside >= 0: return site.tents[f.inside].mark
	return f.n if f.n != null and f.n.is_inside_tree() and f.n.visible else null
func outside(k: String) -> bool: var f := _f(k); return f.inside < 0 and f.n != null and f.car == null and not f.go in ["faint", "foot", "back"]
func watches() -> bool: return _here and state != EMPTY and _lp().distance_to(CENTRE) < 55.0
func sees() -> float: return 2.0 if state >= SEEN else folk.reduce(func(m: float, f: Dictionary) -> float: return maxf(m, f.see if f.n != null else 0.0), 0.0)
func _lp() -> Vector2: return Vector2(lion.position.x, lion.position.z)
## What this one is afraid of just now: the lion, or whoever else has come into the camp.
func _foe(p: Vector2) -> Node3D:
	if raid == null or raid.stage != Raid.ATTACK: return lion
	var m := raid.nearest(p); return m if m else lion
func _ep(p := CENTRE) -> Vector2: var n := _foe(p); return Vector2(n.position.x, n.position.z)
func thrown_at() -> void: News.once("hit", "camp", 0.2)
func sleeping() -> bool: return state <= UNEASY and (day.hour > 22.6 or day.hour < 5.8)
func prompt() -> String:
	if not _here or lion.speed > 3.5 or lion.pose > 0: return ""
	if _food_near(): return "E   steal the sausages"
	if _tent_near() >= 0: return "E   shake the tent"
	var f := _prey(); if f.is_empty(): return ""
	return "E   wake them up" if f.down else "E   say hello" if f.go == "statue" else "E   surprise them" if state <= UNEASY else ""
func _head() -> Vector2: return _lp() + Vector2(-sin(lion.heading), -cos(lion.heading)) * 0.9 * lion.size
func _food_near() -> bool: return not stolen and not locked and _head().distance_to(site.box_at) < 1.9
func _tent_near() -> int:
	for i in 4: if site.to_tent(i, _head()) < 1.1 and folk.any(func(f: Dictionary) -> bool: return f.inside == i): return i
	return -1
## Whoever stands or lies right in front of him.
func _prey() -> Dictionary:
	var best := {}; var bd := 2.7
	for f in folk: if f.n != null and f.inside < 0 and f.car == null: var d: float = f.p.distance_to(_head()); if d < bd: bd = d; best = f
	return best
func to_dict() -> Dictionary: return {lost = _lost, raids = raids, gone = _gone_at, stolen = stolen, beasts = _next_raid}
func from_dict(d: Dictionary) -> void:
	raids = int(d.get("raids", 0)); _gone_at = d.get("gone", -9.0); _next_raid = d.get("beasts", -1.0); _lost = d.get("lost", {}).duplicate(); forget(); stolen = d.get("stolen", false); if stolen: site.tip()
	if day.days >= _gone_at and day.days - _gone_at < 0.12:      # they had just fled: still in the town
		var seats := [0, 0]; state = EMPTY
		for k: String in ["g", "l", "k", "p", "j", "n", "h"]:
			var i := 0 if k in "glkp" else 1; var f := _f(k); if f.dead: continue
			f.car = cars[i]; f.seat = seats[i]; f.i = f.seat; f.thing = "camera"; cars[i].crew.append(f); cars[i].keep = true; seats[i] += 1
		for i in 2: cars[i]._mark(false); cars[i]._show(false); cars[i].out = false; trip[i] = "town"; _due[i] = _gone_at + 0.12
## A saved game is put back, or months go by.
func forget() -> void:
	_end_raid(); _truce = 0.0; if spears: spears.clear()
	_clear(); _fresh()

# ---------------------------------------------------------------- coming and going
func _fresh() -> void:
	state = CALM; stolen = false; site.tidy(); _lock(); site.stand_up(); _hit = [0, 0, 0, 0]; _leave = [0.0, 0.0]; _sly = false; _in = 0.0; _quiet = 0.0; _soon.clear()
	_mourn(); for f in folk: f.see = 0.0; f.inside = -1; f.car = null; f.seat = -1; f.up = false; _reset(f)
	for i in 4: site.door(i, true)
	for i in 2: var c := cars[i]; c._mark(false); c.keep = false; c._empty(true); c._show(false); c.fear = 0.0; c.lane = 0.0; c._lane_to = 0.0; c._steer = 0.0; c.busy = false; c.park(_places[i][0], _places[i][1]); trip[i] = ""; _plan[i] = ""
## Those who were killed do not come back. After some days somebody new has the tent.
const GRIEF := 4.0
func _mourn() -> void:
	for k: String in _lost.keys(): if absf(day.days - float(_lost[k])) > GRIEF: _lost.erase(k)
	for f in folk: f.dead = _lost.has(f.id)
func raid_killed(f: Dictionary) -> void:
	if f.n == null: return
	_lost[f.id] = day.days; bodies.append({id = "dead_" + f.id, n = f.n, p = f.p, pace = 0.0, down = true, dead = true, inside = -1, car = null, marks = f.marks}); f.marks = []; f.n = null; f.dead = true; f.go = ""; f.down = false; f.pace = 0.0
	note.emit("The %s killed someone at the camp" % ("leopard has" if raid and raid.herd.kind == "leopard" else "hyenas have"))
func _bury() -> void:
	for b in bodies:
		for m: Vector3 in b.marks: V.unblock(m)
		if is_instance_valid(b.n): if b.n is Tourist: b.n.compose()
		if is_instance_valid(b.n): V.give_back(b.n)
	bodies.clear()
func _reset(f: Dictionary) -> void:
	for m: Vector3 in f.marks: V.unblock(m)
	f.marks = []; f.go = ""; f.spot = ""; f.chair = -1; f.late = 0.0; f.down = false; f.near = 0.0; f.t = 0.0; f.told = false; f.caught = false; f.warn = 0; if f.n is Tourist: f.n.compose()
func _clear() -> void:
	_bury()
	for f in folk: _reset(f); if f.n != null and f.car == null: V.give_back(f.n); f.n = null
	for f in folk: if f.car != null: f.car = null; f.n = null
	_here = false; _torch.visible = false; _crackle.stop(); _snore.stop(); Lion.runners.erase("camp")
## Is he on the road, or in the town?
func _away(f: Dictionary) -> bool: return f.dead or f.car != null and trip[cars.find(f.car)] != ""
func _want(k: String) -> String:
	if Weather.rain > 0.28 and k != "w": return "T"      # into the tents until it stops
	var w := "T"; for s: Array in DAY[k]: if day.hour < s[0]: w = s[1]; break
	if not nervous() or k == "w": return w
	if k == "g": return "stand" if day.hour > 19.4 or day.hour < 5.8 else w      # the guide keeps watch with the watchman
	return "T" if day.hour > 20.0 else CLOSE.get(w, w)
## What he did here is not forgotten the next day: they stay together, go to their tents early, and lock the food away. After some quiet days they relax.
const CLOSE := {view = "F1", view2 = "F5", wash = "F3", film = "M3", call = "M3"}
func _news(k: String, within: float) -> bool: return not News.last(k, "camp", within).is_empty()
func nervous() -> bool: return not _lost.is_empty() or not trusts() and (_news("campraid", 1.8) or _news("prints", 0.9) or not News.last("cow", "camp", 0.9).is_empty())
## He drove the hyenas off, and has done them no harm since.
func trusts() -> bool:
	var s := News.last("campsaved", "camp", 6.0); if s.is_empty() or lion.cub: return false
	var r := News.last("campraid", "camp", 6.0); return r.is_empty() or float(r.day) < float(s.day)
func _lock() -> void: locked = _news("stolen", 1.6); site.put_away(locked and not stolen)
var locked := false
func _arrive() -> void:
	_mourn(); _here = true; var i := 0; if not stolen: _lock()
	for f in folk:
		i += 1; f.wait = i * 0.07; if _away(f): continue
		_reset(f); f.see = 0.0; f.doing = ""; f.spot = _want(f.id); f.inside = -1
		if f.id != "w" and state == EMPTY: state = CALM
		if f.spot == "T": f.inside = CAST[f.id][1]; f.n = null
		elif f.spot == "round": f.p = _round(f)
		else: f.p = _spots[f.spot].at; f.h = _spots[f.spot].yaw
	_doors()
func _doors() -> void: for i in 4: site.door(i, not folk.any(func(f: Dictionary) -> bool: return f.inside == i))
func _round(f: Dictionary) -> Vector2: return on(sin(f.leg * TAU / 9.0) * 15.6 + 0.3, cos(f.leg * TAU / 9.0) * 15.0)

func _physics_process(dt: float) -> void:
	if site == null or folk.is_empty(): return
	_tick += 1; var eye := V.eye(); var e2 := Vector2(eye.x, eye.z); var far := e2.distance_to(CENTRE); var many := V.share() > 0.0
	if not many and (_here or cars[0].out or cars[1].out): forget(); for c in cars: c._mark(false); c._show(false); c.out = false
	elif many and trip[0] == "" and not cars[0].out: forget()
	for i in 2: var c := cars[i]; if c.out: c.step(dt); if c.state == SafariCar.PARKED: c._mark(c.real)
	if many: _trips(dt)
	if far > 620.0 or not many:
		if _here: _off()
		return
	if _tick % 6 == 0: _beasts(0.1)
	var lit := []; for i in 4: var there := folk.filter(func(f: Dictionary) -> bool: return f.inside == i); lit.append(0.0 if state == EMPTY else 1.0 if state == PANIC and not there.is_empty() else 0.16 if sleeping() else 0.55 if day.hour > 17.0 else 0.35)
	site.step(dt, day.hour, lit, state != EMPTY)
	if _here and far > FAR and not folk.any(func(f: Dictionary) -> bool: return f.n != null and f.car == null and f.p.distance_to(e2) < 150.0): _off()      # not while he runs after one of them
	elif not _here and far < NEAR: _arrive()
	if not _here: return
	_t += dt
	if _tick % 6 == 0: _watch(0.1)
	for f in folk: _one(f, dt)
	if _tick % 6 == 0: Lion.runners.camp = folk.filter(func(f: Dictionary) -> bool: return f.n != null and f.car == null and f.pace > 3.0).map(func(f: Dictionary) -> Vector2: return f.p)
	_boarding(dt); _noises(dt)
	if _bite > 0.0: _bite -= dt; lion.rig.feed = maxf(lion.rig.feed, smoothstep(0.0, 0.35, _bite) * smoothstep(1.9, 1.5, _bite)); lion.rig.chewing = true; lion.speed = minf(lion.speed, 0.4)
## He went away. Those on the road stay on the road; the others are back at their fire the next time he looks.
func _off() -> void:
	_end_raid(); _bury()
	for f in folk:
		if _away(f): continue
		if f.car != null: f.car.crew.erase(f); f.car = null; if f.n: f.n.reparent(V, false)
		_reset(f); f.inside = -1; if f.n: V.give_back(f.n); f.n = null
	for i in 2: _plan[i] = ""; if trip[i] == "": cars[i].keep = false
	_here = false; _torch.visible = false; _crackle.stop(); _snore.stop(); Lion.runners.erase("camp"); site.stand_up(); _soon.clear(); _hit = [0, 0, 0, 0]; _sly = false; _in = 0.0
	state = CALM if folk.any(func(f: Dictionary) -> bool: return f.id != "w" and not _away(f)) else EMPTY

# ---------------------------------------------------------------- the road to the town
func _routes() -> void:
	var t := Savanna.tracks()[2]; var big := Savanna.tracks()[0]; var ci := _nearest(t, on(0, 33)); var j := _nearest(big, t[0]); var way: PackedVector2Array = city.edge.ways_in[TOWN]; var o := (way[1] - way[0]).normalized(); var n := big.size() - 9; _gate_at = way[0]
	var pts := PackedVector2Array(); for i in range(ci + 11, 6, -1): pts.append(t[i])
	pts.append_array(Visitors.bend(t[6], (t[5] - t[6]).normalized(), big[j + 6], (big[j + 7] - big[j + 6]).normalized())); pts.append_array(big.slice(j + 7, n))
	pts.append_array(Visitors.bend(big[n], (big[n + 1] - big[n]).normalized(), way[0] - o * 9.0, o)); pts.append_array(way); _road = V.way(pts); var home := pts.duplicate(); home.reverse()
	for i in 2:
		var x := -6.5 if i == 0 else 6.5; _start[i] = _nearest(_road.p, on(x - 9.0, 33)); var end := _nearest(home, on(x + 17.0, 33)); _ways_in.append(V.way(home.slice(0, end + 1)))
		var h: float = _places[i][1]; var f := Vector2(-sin(h), -cos(h)); _ways_back.append(V.way(Visitors.bend(_places[i][0] - f * float(cars[i].kit.base) * 0.5, f, home[end], (home[end] - home[end - 1]).normalized(), 12)))
static func _nearest(l: PackedVector2Array, p: Vector2) -> int:
	var b := 0; for i in l.size(): if l[i].distance_squared_to(p) < l[b].distance_squared_to(p): b = i
	return b
func _unseen(p: Vector2) -> bool: var q := Vector3(p.x, world.ground(p.x, p.y), p.y); return V.hidden_from_view(q) or q.distance_to(V.eye()) > 170.0
func _clear_of_him(r := 62.0) -> bool: return not lion.visible or _lp().distance_to(CENTRE) > r
func _trips(dt: float) -> void:
	var near := false
	for i in 2:
		var c := cars[i]; if trip[i] == "": continue
		var eye := V.eye(); if c.out and c.real and c.middle().distance_to(_gate_at) < 40.0: near = true
		match trip[i]:
			"out":                                             # through the gate and away
				if c.arrived() and (not c.real or V.hidden_from_view(c.position) or c.position.distance_to(eye) > 170.0): c._mark(false); c._show(false); c.out = false; trip[i] = "town"; _due[i] = maxf(_due[i], day.days + 0.05)
			"town":
				if day.days >= _due[i] and day.hour > 6.2 and day.hour < 17.7 and _clear_of_him(75.0) and _unseen(_ways_in[i].p[0]) and not (trip[1 - i] == "in" and cars[1 - i].at < 40.0): c.start(_ways_in[i], 0); c._temper = 0.95; c.busy = true; c.keep = true; trip[i] = "in"
			"in":
				if c.state == SafariCar.FLEE or not _clear_of_him() and c.flat().distance_to(CENTRE) < 130.0: _round_again(i)
				elif c.arrived():
					if c.real: c.ring = _ways_back[i]; c.at = float(_nearest(c.ring.p, c.rear)); c.lane = 0.0; c._lane_to = 0.0; c.speed = 0.0; c.state = SafariCar.BACK; trip[i] = "back"
					else: _home(i)
			"back": if c.at < 0.4 or not c.real: _home(i)
			"tour":
				if day.days >= _due[i] and c.state == SafariCar.DRIVE and _clear_of_him(75.0) and _tick % 6 == 0:      # they pass their own turning: home
					var r: Dictionary = _ways_in[i]; var q: Vector2 = c.rear if c.real else c.flat(); var k := _nearest(r.p, q); if k > 8 and k < r.p.size() - 12 and r.p[k].distance_to(q) < 3.0 and (r.p[k + 1] - r.p[k]).normalized().dot(c._along(c.at)) > 0.9: c.ring = r; c.at = k; c.busy = true; trip[i] = "in"
	var want := 1.0 if near else 0.0; if _gate != want: _gate = move_toward(_gate, want, dt * 0.6); city.barrier.swing(TOWN, _gate)
## He is at the camp, or after them: they drive on and look in later.
func _round_again(i: int) -> void:
	var c := cars[i]; var w := V.way_on(c.middle(), c.fwd()); if w.is_empty(): return
	c.ring = w[0]; c.at = w[1]; c.busy = false; c.subject = null; trip[i] = "tour"; _due[i] = day.days + 0.02
func _home(i: int) -> void:
	var c := cars[i]; c.park(_places[i][0], _places[i][1]); c.busy = false; trip[i] = ""; _plan[i] = ""; _leave[i] = 0.0; var l := c.crew.duplicate(); var k := 0
	if state == EMPTY: state = CALM; stolen = false; site.tidy(); _lock(); site.stand_up(); _hit = [0, 0, 0, 0]; _sly = false; _in = 0.0
	for f: Dictionary in l:
		if _here and f.n != null: _get_out(f); f.late = 0.3 + k * 0.7; k += 1
		else: c.crew.erase(f); if f.n: V.give_back(f.n); f.n = null
		f.car = null; f.go = ""; if _here and f.n == null: f.p = _door(c, f.seat); f.wait = k * 0.3
	c.keep = false; if _here: _say(1.5, [["cg_welcome", "cp_seven"], ["cn_part2"], ["ch_review"], ["ck_car"], ["cw_karibu", "cg_welcome"], ["cl_shield", "ck_behind"], ["cp_hotel"]] if raids > 0 else [["cw_karibu"], ["cj_know"]])
func _depart(i: int, flee: bool) -> void:
	var c := cars[i]; c.keep = true; c._mark(false); c.lane = 0.0; c._lane_to = 0.0; c.speed = 0.0; c.state = SafariCar.DRIVE; c._temper = 1.0 if flee else 0.85; _plan[i] = ""; c._tired = 0.0
	if flee: c.ring = _road; c.at = _start[i]; c.busy = true; trip[i] = "out"; _due[i] = day.days + 0.07; c.scare()
	else: var w := V.way_on(c.middle(), c.fwd()); c.ring = w[0]; c.at = w[1]; c.busy = false; trip[i] = "tour"; _due[i] = day.days + 0.10

# ---------------------------------------------------------------- other hunters
func raid_ready() -> bool: return _here and state <= SEEN and folk.filter(func(f: Dictionary) -> bool: return outside(f.id) and f.id != "w").size() > 0
func raid_people() -> Array: return folk.filter(func(f: Dictionary) -> bool: return raid_open(f) and not f.id in ["w", "g"] and f.p.distance_to(CENTRE) < 95.0) + bodies
func raid_open(f: Dictionary) -> bool: return f.n != null and f.inside < 0 and f.car == null
func raid_on() -> void:
	if state >= PANIC: state = SEEN
	_seen_him = false; var w := _f("w"); w.spears = 5; w.next = _tick + 480; w.aim = 0; panic(); if w.inside >= 0: _come_out(w)
## Pulled down. If nobody helps, that is the end: raid_killed().
func raid_caught(f: Dictionary) -> void:
	if f.down: return
	_reset(f); f.go = "faint"; f.late = 0.0; f.t = 0.0; f.caught = true; V.cried.emit(f.n, f.n.woman, false)
func _end_raid() -> void: if raid: raid.clear(); raid = null
func _beasts(dt: float) -> void:
	if raid != null:
		raid.step(dt); if not raid.over: return
		var r := raid; _end_raid(); _next_raid = day.days + randf_range(1.4, 2.8); _met = day.days + 0.12; var fought := r.stage == Raid.ATTACK
		if r.by_lion > 0: _truce = 50.0; News.add("campsaved", "camp"); saved.emit(r.herd.kind); note.emit("The camp is safe. They saw who did it" if fought else "They never knew you were there"); if life: life.tell("Drove %s away from a camp full of people." % ("a leopard" if r.herd.kind == "leopard" else "a clan of hyenas"))
		if fought: _relief(r.by_lion > 0, r.killed > 0)
		return
	if _tick % 60 or not _here or state != CALM or _truce > 0.0 or Lion.away or lion.held or life == null or life.leaping or life.over: return
	if _met > day.days + 1.0: _met = -1.0
	if day.days > _met and _lp().distance_to(CENTRE) > 34.0 and raid_ready() and Clan.mobbing(lion) == null:      # a clan that comes by, at any hour
		var by := Raid.pick(get_tree(), CENTRE, 80.0, false); if by: beset(by); raid.t = 30.0; return
	if _next_raid < 0.0 or _next_raid > day.days + 4.0: _next_raid = day.days + randf_range(0.4, 1.4)
	if day.days < _next_raid or day.hour < 18.7 or day.hour > 21.8 or Weather.rain > 0.28 or Clan.mobbing(lion) or lion.hunt.state in [Hunt.HOLD, Hunt.FINISH]: return
	var d := _lp().distance_to(CENTRE); if d < 34.0 or not raid_ready(): return
	var h := Raid.pick(get_tree(), CENTRE, 260.0, true); if h and randf() < 0.12: beset(h)
func beset(h: Herd) -> void: raid = Raid.on(h, self, CENTRE, 34.0, 6.5); note.emit("A leopard is stalking the people at the camp" if h.kind == "leopard" else "Hyenas are closing in on the people at the camp")
func _relief(by_him: bool, grief := false) -> void:
	state = CALM; _quiet = 0.0; _soon.clear()
	for f in folk: f.see = 0.0; f.warn = 0; if f.go in ["car", "tent", "statue", "laps", "film"]: _reset(f)
	site.stand_up(); if grief: return
	if by_him: _say(1.2, [["cg_twenty"], ["cl_saved", "ck_team"], ["cw_asante"], ["cw_nani"], ["cj_deserves"], ["cn_good"], ["cn_died"], ["ch_obliged"], ["cp_thanks"]]); _say(9.0, [["cg_twenty"], ["cl_saved", "ck_team"], ["cw_asante"], ["cw_nani"], ["cj_deserves"], ["cn_good"], ["cn_died"], ["ch_obliged"], ["cp_thanks"]])
	else: _say(1.0, [["cg_never"], ["cp_hotel"], ["cg_count"], ["cl_shield", "ck_behind"]])

# ---------------------------------------------------------------- what they notice
func _watch(dt: float) -> void:
	if raid != null and raid.stage == Raid.ATTACK:
		if not _seen_him and _lp().distance_to(CENTRE) < 32.0 and lion.visible: _seen_him = true; _say(0.6, [["cl_aswell"], ["cj_goon"], ["cg_nobody"], ["cj_goon", "cn_good"]])
		return
	if _truce > 0.0:                                           # he has just helped them: they stare at him, and let him go
		_truce -= dt; _quiet = 0.0; for f in folk: f.see = 0.0
		return
	if state == EMPTY:
		if folk.any(func(f: Dictionary) -> bool: return f.id != "w" and f.go == "" and f.car == null and f.inside < 0 and f.n != null): state = CALM; site.stand_up()
		return
	var here := _lp(); var d := here.distance_to(CENTRE); var top := 0.0; var who := {}; var ls: Array = get_tree().get_nodes_in_group("lions").filter(func(l: Lion) -> bool: return l.visible and Vector2(l.position.x, l.position.z).distance_to(CENTRE) < 70.0)
	for f in folk:
		if f.n == null or f.inside >= 0 or f.car != null or f.go in ["faint", "foot", "back"]: f.see = 0.0; continue
		var much := 0.0; var close := INF; for l: Lion in ls: much = maxf(much, _notices(f, l)); close = minf(close, f.p.distance_to(Vector2(l.position.x, l.position.z)))
		f.see = clampf(f.see + (much * dt if much > 0.0 else -0.16 * dt), 0.0, 1.3 if close < 30.0 or state >= SEEN and close < 45.0 else maxf(0.6, f.see - 0.3 * dt)); if f.see > top: top = f.see; who = f      # far away he only makes them uneasy
	if d < 16.0 and state <= UNEASY and lion.visible: _in += dt
	if _sly and d > 45.0 and state <= UNEASY: _sly = false; _in = 0.0; News.once("prints", "camp", 0.4)      # they find his prints later
	if _in > 2.5 and not _sly: _sly = true; note.emit("You are in the camp. Nobody has seen you")
	match state:
		CALM:
			if top > 0.38: state = UNEASY; _quiet = 0.0; for f in folk: if outside(f.id): f.late = randf_range(0.2, 1.6)
			if top > 0.38: talk.emit([["cw_who"]] if who.id == "w" else [["cg_quiet"]] if who.id == "g" else [["cl_hear", "ck_wind"], ["cn_move", "ch_ante"], ["cj_dave"]], true)
		UNEASY:
			_quiet = _quiet + dt if top < 0.3 else 0.0; if _quiet > 7.0: state = CALM
		SEEN:
			var near := INF; for f in folk: if outside(f.id): near = minf(near, f.p.distance_to(here))
			var visible_ := top > 0.7; _quiet = 0.0 if visible_ else _quiet + dt; _nerve -= dt * (1.0 + clampf((20.0 - near) / 5.0, 0.0, 3.0)) if visible_ and near < 34.0 else 0.0
			if near < (2.2 if trusts() else 6.5) or _nerve <= 0.0: panic()
			elif _quiet > 14.0 and near > 26.0: _calm()
		PANIC:
			if folk.all(func(f: Dictionary) -> bool: return f.id == "w" or _away(f) or f.down or f.go in ["foot", "back"] and f.p.distance_to(CENTRE) > 34.0): _won(); return
			_quiet = _quiet + dt if d > 70.0 else 0.0; if _quiet > 12.0: _calm()
	if state < PANIC: for f in folk: if outside(f.id) and lion.rushing(f.p, 32.0) and not site.hides(f.p, here): panic(); break
	if state == UNEASY and top >= 1.0 or state == CALM and top >= 1.0: _seen(who)
## How fast this one becomes sure that there is a lion: 0 not at all. Tents and cars hide him, darkness and grass help him.
func _notices(f: Dictionary, l: Lion) -> float:
	var at := Vector2(l.position.x, l.position.z); var v: Vector2 = at - f.p; var d := v.length(); if d > 60.0: return 0.0
	var dark := 1.0 - Savanna.daylight; var by_fire := smoothstep(17.0, 8.0, at.distance_to(CENTRE)); var reach := 15.0 if l.pose > 0 else lerpf(34.0, lerpf(15.0, 8.5, world.cover(at.x, at.y)), clampf(l.rig.stalk, 0.0, 1.0)) if l.speed < 4.0 else 46.0
	reach *= lerpf(1.0, lerpf(0.5, 0.95, by_fire), dark) * lerpf(0.75, 1.0, l.size) * (1.0 + 0.04 * minf(raids, 4) + (0.22 if nervous() else 0.0)); if f.id == "w": reach *= 1.35; if f.id == "n": reach *= 0.8
	var front := Vector2(-sin(f.h), -cos(f.h)).dot(v / maxf(d, 0.01)); reach *= 1.0 if front > 0.25 else 0.62 if front > -0.35 else 0.22; if f.doing == "phone": reach *= 0.6
	if f.id == "w" and dark > 0.5 and front > 0.93 and d < 20.0: reach = 24.0      # his torch
	if site.hides(f.p, at): reach = 0.0
	var ear := maxf(l.speed - 1.6, 0.0) * 2.3 * (1.0 - clampf(l.rig.stalk, 0.0, 1.0) * 0.7); reach = maxf(reach, ear)      # heavy feet behind them
	return 0.0 if d > reach else lerpf(0.45, 2.6, pow(1.0 - d / reach, 0.8))
func _seen(f: Dictionary) -> void:
	state = SEEN; _nerve = 45.0 if trusts() else 4.5 if nervous() else 7.5; _quiet = 0.0; var again := raids > 0 and randf() < 0.75
	for o in folk: if o.n: o.late = 0.0 if o == f else randf_range(0.25, 1.3)
	if trusts(): talk.emit([["cg_pass"], ["ck_paw"], ["cw_let"], ["cj_earned"]], true); return
	talk.emit(([["ck_him"], ["cg_back"]] if again else [{g = ["cg_norun"], h = ["ch_real"], k = ["ck_kitty"], n = ["cn_rec"], w = ["cw_who", "cg_norun"], j = ["cg_norun"]}.get(f.id, ["ch_real"]), ["cg_norun"], ["ch_real", "ck_kitty"]]), true)
func roar_heard(from: Vector3) -> void:
	if not _here or state == EMPTY: return
	var d := Vector2(from.x, from.z).distance_to(CENTRE); if d < 48.0: panic()
	elif d < 400.0 and state <= UNEASY: for f in folk: if outside(f.id): f.see = maxf(f.see, 0.32); f.late = randf_range(0.2, 1.5)
	if d >= 48.0 and d < 700.0 and state <= UNEASY and not sleeping(): talk.emit([["cp_noise1", "cg_notfrog"], ["cg_notfrog"]], true)
func _calm() -> void:
	state = CALM; _quiet = 0.0
	for f in folk: f.see = 0.0; if f.go in ["car", "tent", "statue", "laps", "film"]: _reset(f)
	site.stand_up(); _say(0.5, [["cl_shield", "ck_behind"], ["ch_never"], ["cp_hotel"], ["cg_never"], ["cj_alive"], ["cn_views"], ["cl_gone"], ["cg_count"]])

# ---------------------------------------------------------------- everybody runs
func panic() -> void:
	if state >= PANIC or not _here: return
	var blind := state <= UNEASY and raid == null; var beasts := raid != null and raid.stage == Raid.ATTACK; _truce = 0.0; state = PANIC; _quiet = 0.0; _t = 0.0; _soon.clear(); var here := _lp(); var out_ := folk.filter(func(f: Dictionary) -> bool: return f.id != "w" and f.n != null and f.inside < 0 and f.car == null and not f.go in ["faint", "foot"]); var car := cars[0] if _free(cars[0]) else cars[1] if _free(cars[1]) else null
	if blind and out_.size() > 0: note.emit("They never saw you coming")
	for i in 2: if trip[i] == "" and _plan[i] == "tour": _plan[i] = ""
	out_.shuffle(); out_.sort_custom(func(a: Dictionary, _b: Dictionary) -> bool: return a.id == "g"); var used := {}; var seats: Array = car.crew.map(func(f: Dictionary) -> int: return f.seat) if car else []
	for f in out_:
		if f.chair >= 0: site.topple(f.chair); f.chair = -1
		var way := "car" if car and f.id == "g" else "tent"
		if f.id != "g":
			var l: Dictionary = WAYS[f.id].duplicate(); var sum := 0.0
			for k: String in l:
				if k == f.last and k != "car": l[k] *= 0.25
				if used.get(k, 0) >= {car = 6, foot = 2, tent = 2}.get(k, 1) or k == "car" and car == null: l[k] = 0.0
				sum += l[k]
			var x := randf() * sum; way = "foot"; for k: String in l: x -= l[k]; if x <= 0.0 and l[k] > 0.0: way = k; break
		used[way] = used.get(way, 0) + 1; f.last = way; _reset(f); f.late = randf_range(0.0, 0.5); f.doing = ""
		if way == "car":
			if seats.size() >= 4 and car == cars[0] and _free(cars[1]): car = cars[1]; seats = car.crew.map(func(q: Dictionary) -> int: return q.seat)      # the first is full
			var seat := 0
			while seat in seats: seat += 1
			seats.append(seat); _to_car(f, car, seat)
		else: _go(f, way)
	var k := 0; for f in out_: if f.id != "g" and k < 3: k += 1; V.cried.emit(f.n, f.n.woman, false)
	if out_.size() > 2: V.cried.emit(site.chairs[0].n, true, true)
	if beasts:
		var cat := raid.herd.kind == "leopard"; talk.emit([["cw_chui", "cg_chui"], ["cw_chui"], ["cg_chui"]] if cat else [["cw_fisi", "cg_fisi"], ["cw_fisi"], ["cg_fisi", "ch_nothing"]], true); _say(5.0, [["ch_nothing"], ["ck_tv"]] if cat else [["cp_laugh"], ["ck_tv"], ["ch_nothing"]]); return
	talk.emit([["cj_run", "cl_bags"], ["ch_wrong", "cg_car"], ["cn_channel", "cg_car"], ["ck_trousers"], ["cg_car", "cw_told"], ["cp_home"]] if out_.size() > 1 else [["cp_outside"], ["cj_breath"], ["cl_wake", "ck_five"]], true)
	if used.has("foot"): _say(3.0, [["cw_swala"], ["cg_thisway"], ["cg_accountant"]])
## One of them starts to lose their head in their own way.
func _go(f: Dictionary, way: String) -> void:
	f.go = way; f.t = 0.0; f.near = 0.0; f.down = false; f.told = false
	match way:
		"tent": f.goal = _tent_for(f, _ep(f.p))
		"faint": f.late = randf_range(0.7, 2.6)
		"foot": f.way = _far_place(f); _say(randf_range(1.2, 2.6), [[RUN[f.id]]] if RUN.has(f.id) else [["cg_accountant"]])
		"statue": _say(2.0, [["ch_tree", "cg_trees"], ["ch_tree"]] if f.id == "h" else [["ck_statue", "cj_dino"], ["ck_statue"]])
		"laps": f.t = randf_range(9.0, 13.0); f.turn = 1.0 if randf() < 0.5 else -1.0; _say(2.2, [["cj_circle", "cp_straight"], ["cj_circle"]]); _say(8.0, [["cj_chasing"]])
		"film": f.t = randf_range(5.0, 8.0); _say(1.0, [["cn_stream"], ["cn_battery"]])
## Somewhere out in the grass, away from him.
func _far_place(f: Dictionary) -> Vector2:
	var it := _ep(f.p); var away: Vector2 = f.p - it; var best: Vector2 = f.p + away.normalized() * 30.0; var bs := -INF
	for i in 18:
		var p := CENTRE + Vector2.from_angle(randf() * TAU) * randf_range(46.0, 82.0); if not Savanna.inside(p, 30.0) or Savanna.pool_dist(p) < 16.0 or not world.is_free(p, 1.4): continue
		var s: float = minf(Geometry2D.get_closest_point_to_segment(it, f.p, p).distance_to(it), 12.0) * 3.0 + p.distance_to(it) * 0.35 - f.p.distance_to(p) * 0.15 - 14.0 * folk.filter(func(o: Dictionary) -> bool: return o != f and o.go == "foot" and o.way.distance_to(p) < 25.0).size(); if s > bs: bs = s; best = p
	return best
## Somebody is going to say something in a moment, if nobody else is speaking then.
func _say(after: float, choices: Array) -> void: _soon.append([after, choices, 7.0])
func _free(c: SafariCar) -> bool: return trip[cars.find(c)] == "" and c.out and c.state == SafariCar.PARKED and c.real
func _to_car(f: Dictionary, c: SafariCar, seat: int) -> void: f.go = "car"; f.goal = cars.find(c); f.seat = seat
## The tent he can reach best without running past the lion.
func _tent_for(f: Dictionary, here: Vector2) -> int:
	var best := 0; var bs := INF
	for i in 4: var q := site.door_at(i); var s: float = f.p.distance_to(q) + 14.0 * smoothstep(9.0, 2.0, Geometry2D.get_closest_point_to_segment(here, f.p, q).distance_to(here)) + (0.0 if i == CAST[f.id][1] else 3.0) + 2.5 * _hit[i]; if s < bs: bs = s; best = i
	return best
func _won() -> void:
	raids += 1; News.add("campraid", "camp", {food = stolen}); _gone_at = day.days; state = EMPTY; for i in 4: site.door(i, true)
	for i in 2: if trip[i] in ["out", "town"]: _due[i] = maxf(_due[i], day.days + 0.10)
	note.emit("The camp is yours" + (". They left the sausages" if not stolen else "")); if life: life.tell("Chased a whole camp of tourists away." if raids == 1 else "Emptied the camp again, for the %s time." % ["second", "third", "fourth", "fifth"][mini(raids - 2, 3)] if raids < 6 else "The camp ran from him once more.")
	_say(2.5, [["cw_gone"], ["cw_all"]])

## He strikes: at a tent, at the cool box, or at the air behind somebody's back.
func struck() -> void:
	if not _here: return
	if _food_near(): _steal(); return
	var i := _tent_near(); if i >= 0: _rattle(i); return
	for k in 4: if site.to_tent(k, _head()) < 1.1: site.shake(k, 0.8); _play(_shake, site.tents[k].mark.position, 0.0); return
	var f := _prey(); if f.is_empty(): return
	if f.down: f.near = 9.0 if f.told else f.near; f.told = true; talk.emit([[SNIFF[f.id]]], true)
	elif f.go == "statue": f.near = 9.0
	elif state < PANIC: panic()
func _play(p: AudioStreamPlayer3D, at: Vector3, db: float) -> void: p.position = at; p.volume_db = db; p.pitch_scale = randf_range(0.93, 1.06); p.play()
func _steal() -> void:
	stolen = true; if not trusts(): News.once("stolen", "camp", 0.05)
	site.tip(); _play(_clank, site.v3(site.box_at, 0.4), 0.0); _bite = 1.9; lion.hunt.food = minf(lion.hunt.food + 0.16, 1.0); if life: life.tell("Stole the sausages out of a tourist camp.")
	for f in folk: if outside(f.id) and f.p.distance_to(site.box_at) < 16.0: f.see = maxf(f.see, 0.75)
	if trusts(): talk.emit([["cj_earned"]], true); return
	talk.emit([["cj_let", "ch_bacon"], ["ck_sausage", "ch_bacon"], ["ch_bacon"]], true)
func _rattle(i: int) -> void:
	site.shake(i, 1.35); _shake.stream = load("res://audio/people/shake%d.wav" % randi_range(1, 2)); _play(_shake, site.tents[i].mark.position + Vector3.UP, 2.0); _hit[i] += 1; var there := folk.filter(func(f: Dictionary) -> bool: return f.inside == i and f.id != "w")
	if there.is_empty(): return
	var asleep := state <= UNEASY; if asleep: panic()
	var loud: Dictionary = there.pick_random(); V.cried.emit(site.tents[i].mark, CAST[loud.id][0].begins_with("f"), false); var say := {l = "cl_got", k = "ck_hey", p = "cp_occupied", n = "cn_bigger", j = "cj_sandwich", h = "ch_gin", g = "cg_quiet"}
	if _hit[i] < 2: talk.emit(there.map(func(f: Dictionary) -> Array: return [say[f.id]]), true); return
	_hit[i] = 0; var car := cars[1] if _free(cars[1]) else cars[0] if _free(cars[0]) else null; var taken := folk.filter(func(f: Dictionary) -> bool: return car != null and (f.car == car or f.go == "car" and cars[f.goal] == car)).map(func(f: Dictionary) -> int: return f.seat); var n := 0      # out they come
	for f in there:
		f.inside = -1; f.p = site.door_at(i, 1.2); f.h = site.tents[i].yaw + PI; f.wait = 0.0; f.doing = ""; f.see = 1.0; _reset(f); var seat := 0
		while seat in taken: seat += 1
		if car and seat < 6 and randf() < 0.85: taken.append(seat); _to_car(f, car, seat)
		else: _go(f, "foot" if f.id == "g" or randf() < 0.85 else "faint")
		f.late = n * 0.35; n += 1
	_doors(); talk.emit([["cp_home"], ["ck_trousers"], ["cn_bigger"], ["cl_got"], ["ch_wrong"], ["cj_run"]], true)

# ---------------------------------------------------------------- the cars
func _boarding(dt: float) -> void:
	if state == CALM and int(day.days) != _toured and day.hour > 9.7 and day.hour < 10.5 and trip[0] == "" and trip[1] == "" and _free(cars[0]) and ["g", "l", "k", "j"].all(func(k: String) -> bool: return outside(k)):      # the morning drive
		_toured = int(day.days); _plan[0] = "tour"; var s := 0; for k: String in ["g", "l", "k", "j"]: var f := _f(k); _reset(f); f.late = s * 0.8; _to_car(f, cars[0], s); s += 1
		_say(0.3, [["cg_drive", "cl_dibs"], ["cg_drive", "cj_forme"]])
	for i in 2:
		var c := cars[i]; if not c.out or trip[i] != "": continue
		var in_ := folk.filter(func(f: Dictionary) -> bool: return f.car == c); if in_.is_empty(): _leave[i] = 0.0; continue
		if state != PANIC and _plan[i] != "tour": for f in in_: _get_out(f)
		if state != PANIC and _plan[i] != "tour": continue
		var late := folk.filter(func(f: Dictionary) -> bool: return f.go == "car" and f.car == null and f.goal == i); _leave[i] += dt; var driver: Array = in_.filter(func(f: Dictionary) -> bool: return f.seat == 0); var guide: bool = driver.size() > 0 and driver[0].id == "g"
		if _plan[i] == "tour": if late.is_empty() and _leave[i] > 1.5 or _leave[i] > 40.0: _depart(i, false); for f in late: _reset(f)
		if _plan[i] == "tour" or trip[i] != "": continue
		if _leave[i] - dt <= 0.0 and not guide: talk.emit([["cj_manual", "ch_learn"], ["cj_manual"], ["ck_drive"]], true)
		if (late.is_empty() and _leave[i] > (1.2 if guide else 3.6)) or _leave[i] > 11.0:
			for f in late: _reset(f); _go(f, "foot")
			if driver.is_empty(): in_[0].seat = 0; in_[0].i = 0
			_depart(i, true); _say(0.4, [["cl_forgot", "cl_drive"]] if _f("l").car == c and _f("k").car == null and randf() < 0.7 else [["cg_belts"], ["ck_drive"], ["cn_views"], ["cl_shield", "ck_behind"], ["cg_never"]]); _say(9.0, [["cg_count"], ["cp_hotel"], ["ch_never"], ["cj_alive"]])
func _door(c: SafariCar, seat: int) -> Vector2: var q: Vector3 = c.global_transform * Vector3(1.3 if seat % 2 == 0 else -1.3, 0, [-0.35, -0.35, 0.6, 0.6, 1.5, 1.5][seat]); return Vector2(q.x, q.z)
func _get_in(f: Dictionary, c: SafariCar) -> void: f.n.compose(); f.car = c; c.keep = true; f.go = ""; f.i = f.seat; f.up = false; f.yaw = 0.0; f.k = 0.0; f.thing = "camera"; c.crew.append(f); c.take_in(f)
func _get_out(f: Dictionary) -> void: var c: SafariCar = f.car; f.p = _door(c, f.seat); c.crew.erase(f); f.n.reparent(V, false); f.car = null; f.go = ""; f.doing = ""; f.spot = ""

# ---------------------------------------------------------------- one of them
func _one(f: Dictionary, dt: float) -> void:
	if f.car != null or f.dead: return
	if f.inside >= 0:
		if f.id == "w":
			if state == EMPTY and _lp().distance_to(site.door_at(3)) > 26.0 or state != PANIC and _lp().distance_to(CENTRE) > 45.0: _come_out(f)
		elif state <= UNEASY and _tick % 40 == 0 and _want(f.id) != "T": f.late -= 0.67; if f.late <= 0.0: _come_out(f)
		return
	if f.n == null:
		f.wait -= dt; if f.wait > 0.0: return
		f.n = V.someone(f.who); if f.id == "w" and not f.n.released.is_connected(_thrown): f.n.released.connect(_thrown)
		f.n.reparent(V, false); f.n.rotation = Vector3.ZERO; f.doing = ""; f.hold = ""; f.n.hold("spear" if f.id == "w" else ""); if f.n is Tourist: f.n.compose()
	f.t -= dt; f.late -= dt; var here := _ep(f.p); var away: Vector2 = f.p - here; var d := away.length(); var goal: Vector2 = f.p; var pace := 0.0; var what := ""; var yaw: float = f.h; var there := true; var chair := -1
	if f.id == "w": var g: Array = _guard(f, here, d); goal = g[0]; pace = g[1]; what = g[2]; yaw = g[3]
	elif f.go == "car":
		var c := cars[f.goal]; if not _free(c): f.go = "tent"; f.goal = _tent_for(f, here); return
		goal = _door(c, f.seat); pace = (1.35 if _plan[f.goal] == "tour" else 4.9) if f.late <= 0.0 else 0.0; if f.p.distance_to(goal) < 0.4: _get_in(f, c); return
	elif f.go == "tent":
		goal = site.door_at(f.goal, 4.2 if f.p.distance_to(site.door_at(f.goal, 4.2)) > 1.0 and site.to_tent(f.goal, f.p) > 0.2 else 1.6); pace = 4.8 if f.late <= 0.0 else 0.0
		if f.p.distance_to(site.door_at(f.goal, 1.6)) < 0.5: _hide(f, f.goal); return
	elif f.go == "faint": _faint(f, dt, d, away); return
	elif f.go == "statue":                                     # does not even breathe
		what = "stand"; f.n.still = f.t < -0.6; f.near = f.near + dt if d < 5.5 else maxf(f.near - dt, 0.0)
		if f.near > 2.6: f.n.compose(); V.cried.emit(f.n, f.n.woman, false); talk.emit([["ch_leaving"]] if f.id == "h" else [["ck_movie"]], true); _go(f, "foot"); _soon.pop_back(); return
	elif f.go == "laps":                                       # round and round the fire
		var r: Vector2 = f.p - CENTRE; var a: float = r.angle() + f.turn * 0.55; goal = CENTRE + Vector2.from_angle(a) * 4.9; pace = 4.7
		if f.t <= 0.0:
			var c: SafariCar = cars[0] if _free(cars[0]) and not cars[0].crew.is_empty() else null; var free := range(6).filter(func(q: int) -> bool: return not folk.any(func(o: Dictionary) -> bool: return o != f and (o.car == c or o.go == "car" and cars[o.goal] == c) and o.seat == q))
			if c == null or free.is_empty(): _go(f, "foot")
			else: _reset(f); _to_car(f, c, free[0])
			return
	elif f.go == "film":                                       # this will be a good one
		what = "photo"; f.thing = "phone"; yaw = atan2(away.x, away.y); if d < 7.5 or f.t <= 0.0: _go(f, "foot"); _soon[-1][1] = [["cn_like"], ["cn_shoes"]]; return
	elif f.go == "foot":
		goal = f.way; pace = 5.0 if f.late <= 0.0 else 0.0; if f.p.distance_to(goal) < 2.5 or d > 60.0 and f.p.distance_to(CENTRE) > 45.0:
			pace = 0.0; what = "look" if d > 45.0 else "stand"; yaw = atan2(away.x, away.y); f.near += dt; if d < 24.0: f.way = _far_place(f)
			if f.near > 7.0 and state in [CALM, EMPTY] and _clear_of_him(55.0) and d > 45.0: f.go = "back"; f.near = 0.0; if randf() < 0.6: _say(1.0, [[BACK[f.id].pick_random()]])
	elif f.go == "back":                                       # over the grass, home
		goal = CENTRE + (f.p - CENTRE).limit_length(12.0); pace = 1.5; if d < 26.0 and lion.visible: _go(f, "foot")
		elif f.p.distance_to(goal) < 1.0: _reset(f)
	elif _truce > 34.0 and d < 60.0 and f.go == "": what = "photo" if f.id == "n" else "stand"; yaw = atan2(away.x, away.y)      # was that a lion?
	elif state == SEEN or state == UNEASY and f.see > 0.25:
		if f.late <= 0.0 and (state == SEEN or f.chair < 0): what = "stand"; yaw = atan2(away.x, away.y); if f.id == "n" and state == SEEN: what = "photo"
		else: return _hold(f)
		if state == SEEN and d < 13.0 and away.length() > 0.1 and world.is_free(f.p + away / d * 1.2, 0.5): goal = f.p + away / d; pace = 0.7      # backwards, slowly
	else:
		var s := _want(f.id); if s != f.spot: f.late = randf_range(0.0, 6.0) if f.spot != "" else 0.0; f.spot = s; f.t = 0.0
		if s == "T":
			var i: int = CAST[f.id][1]; goal = site.door_at(i, 4.2 if site.to_tent(i, f.p) > 0.2 and f.p.distance_to(site.door_at(i, 4.2)) > 0.6 else 1.6); pace = 1.25 if f.late <= 0.0 else 0.0; if f.p.distance_to(site.door_at(i, 1.6)) < 0.4: _hide(f, i); return
		else:
			var q: Dictionary = _spots[s]; goal = q.at; yaw = q.yaw; chair = q.chair; pace = 1.25 if f.late <= 0.0 else 0.0
			if f.p.distance_to(goal) < (0.75 if chair >= 0 else 0.3):
				pace = 0.0; if chair >= 0: what = "sit"; f.p = f.p.lerp(goal, 1.0 - exp(-4.0 * dt))
				elif f.t <= 0.0: f.t = randf_range(4.0, 11.0); what = q.acts.pick_random(); f.thing = q.thing
				else: what = f.doing if f.doing != "walk" else "stand"
	if f.n is Tourist: f.n.wild = 1.0 if pace > 4.0 and f.id in ["l", "h", "j", "p"] and f.go in ["foot", "laps"] else 0.0
	if pace > 0.0 and f.p.distance_to(goal) > 0.05: _walk(f, goal, pace, dt, state == SEEN and f.go == "" and f.id != "w" or f.get("back", false), yaw)
	else:
		f.h = lerp_angle(f.h, yaw, 1.0 - exp(-3.5 * dt)); if what == "": what = "stand"
		f.chair = chair if what == "sit" else -1; _act(f, what); f.pace = 0.0
	_place(f, dt)
	if _tick % 12 == 0: _eyes(f, d)
## Which way they can fall without hitting anything.
func _soft(f: Dictionary, h: float) -> float:
	for o: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3]: var b := Vector2(sin(h + o), cos(h + o)); if [0.9, 1.7].all(func(r: float) -> bool: return world.is_free(f.p + b * r, 0.35) and not cars.any(func(c: SafariCar) -> bool: return c.out and c.flat().distance_to(f.p + b * r) < 2.6)): return h + o
	return h
## Down like a tree. Up again when he has gone, or when he breathes in their face.
func _faint(f: Dictionary, dt: float, d: float, away: Vector2) -> void:
	f.pace = 0.0
	if not f.down:
		if f.t <= 0.0: _act(f, "stand"); f.h = lerp_angle(f.h, _soft(f, atan2(away.x, away.y)), 1.0 - exp(-6.0 * dt)); f.n.look_at_point(_foe(f.p).global_position + Vector3.UP * 0.8)
		if f.late <= 0.0 and f.t <= 0.0:
			f.down = true; f.near = 0.0; f.n.look_away(); f.n.fall(true); if not f.caught: talk.emit([[FAINT[f.id]]], true)
			var back := Vector2(sin(f.h), cos(f.h)); f.n.slope = atan2(world.ground(f.p.x + back.x * 1.5, f.p.y + back.y * 1.5) - world.ground(f.p.x, f.p.y), 1.5); for r: float in [0.45, 1.25]: var m := Vector3(f.p.x + back.x * r, f.p.y + back.y * r, 0.34); f.marks.append(m); V.block(m)
			if not f.caught: _say(1.0, [["cl_down"], ["cg_dead"], ["cj_heavy"]] if f.id == "k" else [["cg_dead"], ["cj_heavy"], ["cw_asleep"]] if f.id in ["h", "j"] else [["cw_asleep"]])
	else:
		if d < 2.6 and not f.told and f.t < -3.0: f.told = true; talk.emit([[SNIFF[f.id]]], true)
		f.near = f.near + dt * (3.0 if _truce > 0.0 else 1.0) if d > 32.0 or _truce > 0.0 else 9.0 if f.near >= 9.0 else 0.0
		if f.near >= 9.0:
			var scared := d < 32.0 and _truce <= 0.0; f.n.fall(false); f.down = false; for m: Vector3 in f.marks: V.unblock(m)
			f.marks = []; f.near = 0.0; f.t = 2.0; f.go = "foot" if scared else ""; f.spot = ""; f.late = 1.9; f.way = _far_place(f); if scared: V.cried.emit(f.n, f.n.woman, false); _say(1.6, [[RUN[f.id]]])
			else: _say(1.4, [[WAKE[f.id]]])
	_place(f, dt)
func _hold(f: Dictionary) -> void: f.pace = 0.0; _place(f, 0.0)
func _act(f: Dictionary, what: String) -> void:
	if f.id != "w":
		var th: String = f.thing if what in ["photo", "binoculars", "phone", "stand", "point"] and f.chair < 0 else ""; if what == "photo" and th == "": th = "phone"
		if th != f.hold: f.hold = th; f.n.hold(th)
	if what == f.doing: return
	f.doing = what; f.n.act(what, 0.25 if what == "run" else 0.5)
func _walk(f: Dictionary, goal: Vector2, pace: float, dt: float, back: bool, yaw: float) -> void:
	var to: Vector2 = goal - f.p; var d := to.length(); var w := to / maxf(d, 0.01); if d > 2.4 and site.floor_at(f.p) - world.ground(f.p.x, f.p.y) < 0.05: w = (w + world.avoid(f.p, w, pace)).normalized()
	if f.go in ["car", "foot", "tent"] and pace > 2.0: var o: Vector2 = f.p - _ep(f.p); if o.length() < 5.0 and o.length() > 0.1: w = (w + o.normalized() * (1.0 - o.length() / 5.0) * 1.4).normalized()
	f.p += w * minf(pace * dt, d); f.h = lerp_angle(f.h, yaw if back else atan2(-w.x, -w.y), 1.0 - exp(-8.0 * dt)); f.pace = pace; f.chair = -1; _act(f, "run" if pace > 3.0 else "walk")
func _place(f: Dictionary, dt: float) -> void:
	var by: Vector2 = f.p - _lp(); if dt > 0.0 and by.length() < 1.3 and not lion.cub and not f.down: f.p += (by.normalized() if by.length() > 0.05 else Vector2.RIGHT) * minf(1.3 - by.length(), 5.0 * dt)      # out of his way
	f.n.pace = f.pace; f.n.position = Vector3(f.p.x, site.floor_at(f.p), f.p.y); f.n.rotation.y = f.h; if _tick % 6 == 0: f.n.feet(world)
func _eyes(f: Dictionary, d: float) -> void:
	if (state == SEEN or state == UNEASY and f.see > 0.2 or f.id == "w" and state == PANIC) and f.late <= 0.0 and d < 70.0: f.n.look_at_point(_foe(f.p).global_position + Vector3.UP * 0.8); return
	if _truce > 30.0 and d < 60.0: f.n.look_at_point(lion.global_position + Vector3.UP * 0.8); return
	if f.chair >= 0 and randf() < 0.05: var o: Dictionary = folk.pick_random(); if o != f and o.n != null and o.car == null and o.inside < 0 and o.p.distance_to(f.p) < 7.0: f.n.look_at_point(o.n.global_position + Vector3.UP * 1.2)
	elif randf() < 0.03 or state == PANIC: f.n.look_away()
func _hide(f: Dictionary, i: int) -> void:
	f.inside = i; f.go = ""; f.late = randf_range(0.0, 8.0); if f.n: V.give_back(f.n); f.n = null
	site.door(i, false); _play(_zip, site.tents[i].mark.position, 0.0 if state == PANIC else -8.0); if state == PANIC: talk.emit([["cp_outside"], ["cj_breath"]], false)
func _come_out(f: Dictionary) -> void: f.p = site.door_at(f.inside, 1.6); f.h = site.tents[f.inside].yaw + PI; f.inside = -1; f.wait = 0.0; f.doing = ""; f.spot = "" if f.id != "w" else f.spot; f.late = 0.0; f.see = 0.0; _doors()
## The watchman: round the tents at night with his torch, by the road in the daytime. He shouts at the lion and stands his ground for a while.
func _guard(f: Dictionary, here: Vector2, d: float) -> Array:
	var face := atan2(f.p.x - here.x, f.p.y - here.y); f.back = false
	if f.aim > 0 and _tick >= f.aim: f.aim = 0; f.doing = ""; f.n.hold("spear" if f.spears > 0 else "stick")
	if f.aim > 0: return [f.p, 0.0, "throw", face]
	if raid != null and raid.stage == Raid.ATTACK:             # between them and the fire
		f.go = ""; var to := CENTRE + (here - CENTRE).limit_length(7.0); if d < 20.0 and _hurl(f, _foe(f.p), Vector2i(330, 560)): return [f.p, 0.0, "throw", face]
		return [to, 3.4, "", face] if f.p.distance_to(to) > 2.5 and d > 4.0 else [f.p, 0.0, "shout", face]
	if state == CALM: f.spears = 3; f.warn = 0
	if _bothers(f, d): return [f.p, 0.0, "throw" if f.aim > 0 else "shout", face]
	if state == PANIC or state == SEEN:
		if state == PANIC and (d < 4.5 or f.spears <= 0 and d < 9.0 or f.go == "tent") and _t > 1.5:
			f.go = "tent"; var i := 3; if site.to_tent(i, here) < 5.0: i = _tent_for(f, here)
			var q := site.door_at(i, 4.2 if site.to_tent(i, f.p) > 0.2 and f.p.distance_to(site.door_at(i, 4.2)) > 1.0 else 1.6); if f.p.distance_to(site.door_at(i, 1.6)) < 0.6: _hide.call_deferred(f, i)
			return [q, 4.6, "", face]
		if f.t <= 0.0: f.t = randf_range(5.0, 8.0); if state == PANIC and d < 45.0: talk.emit([["cw_go"], ["cw_told"]], false)
		return [f.p, 0.0, "shout" if state == PANIC and d < 45.0 else "stand", face]
	f.go = ""; if state == UNEASY and f.see > 0.25: return [f.p, 0.0, "stand", face]
	var s := _want("w") if state != EMPTY else "gate"
	if s == "gate": var q: Dictionary = _spots.gate; if f.p.distance_to(q.at) > 0.4: return [q.at, 1.2, "", q.yaw]
	if s == "gate": if f.t <= 0.0: f.t = randf_range(8.0, 20.0); f.idle = ["stand", "lean"].pick_random()
	if s == "gate": return [f.p, 0.0, f.get("idle", "stand"), _spots.gate.yaw]
	var to := _round(f); if f.p.distance_to(to) < 0.6: f.leg = (f.leg + 1) % 9; f.t = randf_range(2.0, 7.0) if randf() < 0.5 else 0.0
	return [f.p, 0.0, "stand", f.h] if f.t > 0.0 else [to, 1.0, "", f.h]
## He throws when he may. Then he needs a moment to take the next one.
func _hurl(f: Dictionary, at: Node3D, wait: Vector2i) -> bool:
	if f.spears <= 0 or _tick < f.next: return false
	f.mark = at; f.aim = _tick + 78; f.next = _tick + randi_range(wait.x, wait.y); f.doing = "throw"; f.n.hold("spear"); f.n.act("throw", 0.15); return true
func _thrown(from: Transform3D) -> void:
	var f := _f("w"); if f.spears <= 0 or not is_instance_valid(f.mark): return
	f.spears -= 1; spears.fling(from.origin, f.mark, 1.8)
## A lion too close to the tents: first a warning, then the spear. Who turns to go is let go.
func _bothers(f: Dictionary, d: float) -> bool:
	var on_ := state in [SEEN, PANIC] or state == EMPTY and d < 15.0; if not on_ or f.go == "tent" or _truce > 0.0 or state != PANIC and trusts() or lion.cub or not lion.visible or d > (22.0 if f.warn == 0 else 30.0) or d < 3.5: f.warn = 0; return false
	if f.warn == 0:
		f.warn = _tick; f.next = maxi(f.next, _tick + 200); if f.spears > 0: talk.emit([["cw_spear"], ["cw_spear", "cg_throw"]], true)
		if f.spears > 0 and day.days - _warned > 0.02: _warned = day.days; note.emit("The watchman raises his spear. Back off")
	var away: Vector2 = _lp() - f.p; var going := lion.speed > 1.4 and Vector2(-sin(lion.heading), -cos(lion.heading)).dot(away.normalized()) > 0.25; if going: f.next = maxi(f.next, _tick + 60)
	if d < 24.0: _hurl(f, lion, Vector2i(230, 380))
	return f.spears > 0 or f.aim > 0
func _noises(dt: float) -> void:
	for q: Array in _soon.duplicate():
		q[0] -= dt; if q[0] > 0.0: continue
		q[2] -= dt; if not Mouths.busy or q[2] <= 0.0: _soon.erase(q); if q[2] > 0.0: talk.emit(q[1], false); break
	var w := _f("w"); var night := Savanna.daylight < 0.5; _torch.visible = night and w.n != null and w.inside < 0
	if _torch.visible: var aim: float = w.h + (0.35 * sin(_tick * 0.018) if state <= UNEASY and w.see < 0.25 else 0.0); _torch.position = Vector3(w.p.x, site.floor_at(w.p) + 1.25, w.p.y) + Vector3(-sin(aim), 0, -cos(aim)) * 0.35; _torch.rotation = Vector3(-0.13, aim, 0)
	if _tick % 15: return
	var close := lion.position.distance_to(site.v3(CENTRE)); if close < 60.0 and not _crackle.playing: _crackle.position = site.v3(CENTRE, 0.3); _crackle.volume_db = 13.0; _crackle.play(randf() * 9.0)
	elif close > 65.0: _crackle.stop()
	var z := sleeping() and close < 45.0; if z and not _snore.playing: _snore.position = site.tents[2].mark.position + Vector3.UP * 0.5; _snore.volume_db = 2.0; _snore.play(randf() * 9.0)
	elif not z and _snore.playing: _snore.stop()
