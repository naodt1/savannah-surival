class_name Camp
extends Node3D
## The safari camp near the Vulture Rocks: six guests, a guide and a night watchman, their day, and what they do when a lion comes.
## He can sneak in, take their food, shake the tents and chase them all away. Nobody is ever hurt.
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
var world: Savanna; var V: Visitors; var day: Daytime; var lion: Lion; var life: Life
var site: CampSite; var cars: Array[SafariCar] = []; var folk: Array[Dictionary] = []
var state := CALM; var raids := 0; var stolen := false      # the food has been taken
signal note(text: String)
signal talk(choices: Array, urgent: bool)      # each choice is a list of lines; the letter in front says who
var _spots := {}; var _places := []; var _here := false; var _tick := 0; var _t := 0.0; var _nerve := 0.0; var _quiet := 0.0; var _in := 0.0; var _told := false; var _sly := false; var _hit: Array[int] = [0, 0, 0, 0]; var _gone_at := -9.0; var _leave: Array[float] = [0.0, 0.0]; var _bite := 0.0; var _saw := 0.0; var _torch: SpotLight3D
var _shake: AudioStreamPlayer3D; var _zip: AudioStreamPlayer3D; var _clank: AudioStreamPlayer3D; var _crackle: AudioStreamPlayer3D; var _snore: AudioStreamPlayer3D
static func make(who: String) -> Node3D:
	var k := who.substr(5); if k == "w": return Person.make("man", 23)
	return Tourist.make("guide" if k == "g" else who, 40 + k.unicode_at(0), CAST[k][0])
func _ready() -> void: add_to_group("camp"); add_to_group("people")
func on(x: float, y: float) -> Vector2: return CENTRE + Vector2(-OUT.y, OUT.x) * x + OUT * y
func build() -> void:
	site = CampSite.new(); site.world = world; site.C = CENTRE; site.out = OUT; add_child(site); await site.build()
	for i in 2:
		var c := SafariCar.new(); c.V = V; c.number = 7 + i; V.add_child(c); cars.append(c); _places.append([on(-6.5, 13.6) if i == 0 else on(6.5, 13.6), atan2(-OUT.x, -OUT.y) + (-0.45 if i == 0 else 0.45)]); await world._breathe()
	V.camp = self
	for i in 6: _spots["F%d" % i] = {at = site.chairs[i].at, yaw = site.chairs[i].yaw, chair = i}
	for i in 4: _spots["M%d" % i] = {at = site.chairs[6 + i].at, yaw = site.chairs[6 + i].yaw, chair = 6 + i}
	for q: Array in [["cook", on(8.6, 7.9), on(8.6, 6.0), ["talk", "stand", "look"], ""], ["grill", on(8.6, 7.9), on(8.6, 6.0), ["talk", "stand", "look"], ""], ["cars", on(-3.6, 12.2), on(-6.5, 13.4), ["stand", "look", "phone"], ""], ["wood", on(1.6, 3.4), on(0, 0), ["stand", "talk", "look"], ""], ["stand", on(-0.4, 3.3), on(0, 0), ["talk", "stand", "talk", "look"], ""], ["view", on(-15.0, 5.0), on(-60, 40), ["binoculars", "binoculars", "point", "stand"], "binoculars"], ["view2", on(3.4, 17.0), on(20, 60), ["photo", "photo", "stand", "point"], "camera"], ["wash", on(14.0, 4.0), on(15.2, 4.1), ["stand", "look", "talk"], ""], ["film", on(-3.4, 6.6), on(-9.0, 14.0), ["photo", "talk", "photo", "phone"], "phone"], ["call", on(-13.6, 9.6), on(-20, 24), ["phone", "phone", "talk"], "phone"], ["gate", on(2.6, 19.5), on(4, 40), ["stand", "lean", "stand"], "spear"]]:
		var d: Vector2 = q[2] - q[1]; _spots[q[0]] = {at = q[1], yaw = atan2(-d.x, -d.y), chair = -1, acts = q[3], thing = q[4]}
	for k: String in CAST: folk.append({id = k, k = 0.0, n = null, p = CENTRE, h = 0.0, spot = "", t = 0.0, wait = 0.0, go = "", pace = 0.0, doing = "", inside = -1, car = null, seat = -1, see = 0.0, chair = -1, late = 0.0, up = false, yaw = 0.0, thing = "", i = 0, who = "camp_" + k, hold = "", leg = 0})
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
func outside(k: String) -> bool: var f := _f(k); return f.inside < 0 and f.n != null and f.car == null
func watches() -> bool: return _here and state != EMPTY and _lp().distance_to(CENTRE) < 55.0
func sees() -> float: return 2.0 if state >= SEEN else folk.reduce(func(m: float, f: Dictionary) -> float: return maxf(m, f.see if f.n != null else 0.0), 0.0)
func _lp() -> Vector2: return Vector2(lion.position.x, lion.position.z)
func sleeping() -> bool: return state <= UNEASY and (day.hour > 22.6 or day.hour < 5.8)
func prompt() -> String:
	if not _here or lion.speed > 3.5 or lion.pose > 0: return ""
	if _food_near(): return "E   steal the sausages"
	if _tent_near() >= 0: return "E   shake the tent"
	return "E   surprise them" if state <= UNEASY and _prey_near() else ""
func _head() -> Vector2: return _lp() + Vector2(-sin(lion.heading), -cos(lion.heading)) * 0.9 * lion.size
func _food_near() -> bool: return not stolen and _head().distance_to(site.box_at) < 1.9
func _tent_near() -> int:
	for i in 4: if site.to_tent(i, _head()) < 1.1 and folk.any(func(f: Dictionary) -> bool: return f.inside == i): return i
	return -1
func _prey_near() -> bool: return folk.any(func(f: Dictionary) -> bool: return f.n != null and f.inside < 0 and f.car == null and f.p.distance_to(_head()) < 2.6)
func to_dict() -> Dictionary: return {raids = raids, gone = _gone_at if state == EMPTY else -9.0, stolen = stolen}
func from_dict(d: Dictionary) -> void: raids = int(d.get("raids", 0)); _gone_at = d.get("gone", -9.0); forget(); stolen = d.get("stolen", false); if stolen: site.tip()
## A saved game is put back, or months go by.
func forget() -> void:
	_clear(); _fresh(); if day.days - _gone_at < 0.4 and day.days >= _gone_at: _empty()

# ---------------------------------------------------------------- coming and going
func _fresh() -> void:
	state = CALM; stolen = false; site.tidy(); site.stand_up(); _hit = [0, 0, 0, 0]; _leave = [0.0, 0.0]; _told = false; _sly = false; _in = 0.0; _quiet = 0.0
	for f in folk: f.see = 0.0; f.inside = -1; f.car = null; f.go = ""; f.spot = ""; f.chair = -1; f.seat = -1; f.late = 0.0; f.up = false
	for i in 4: site.door(i, true)
	for i in 2: var c := cars[i]; c._mark(false); c._empty(); c._show(false); c.fear = 0.0; c.lane = 0.0; c._steer = 0.0; c.park(_places[i][0], _places[i][1])
func _empty() -> void:
	state = EMPTY; for i in 4: site.door(i, true)
	for c in cars: if c.state == SafariCar.PARKED: c._mark(false); c._show(false); c.out = false
func _clear() -> void:
	for f in folk: if f.n != null and f.car == null: V.give_back(f.n); f.n = null
	for f in folk: if f.car != null: f.car = null; f.n = null
	_here = false; _torch.visible = false; _crackle.stop(); _snore.stop(); Lion.runners.erase("camp")
func _want(k: String) -> String:
	for s: Array in DAY[k]: if day.hour < s[0]: return s[1]
	return "T"
func _arrive() -> void:
	_here = true; var i := 0
	for f in folk:
		i += 1; f.wait = i * 0.07; if state == EMPTY: continue
		f.spot = _want(f.id); f.see = 0.0; f.doing = ""; f.go = ""; f.t = 0.0
		if f.spot == "T": f.inside = CAST[f.id][1]; f.n = null
		elif f.spot == "round": f.p = _round(f); f.inside = -1
		else: f.p = _spots[f.spot].at; f.h = _spots[f.spot].yaw; f.inside = -1
	_doors()
func _doors() -> void: for i in 4: site.door(i, not folk.any(func(f: Dictionary) -> bool: return f.inside == i))
func _round(f: Dictionary) -> Vector2: return on(sin(f.leg * TAU / 9.0) * 15.6 + 0.3, cos(f.leg * TAU / 9.0) * 15.0)

func _physics_process(dt: float) -> void:
	if site == null or folk.is_empty(): return
	_tick += 1; var eye := V.eye(); var far := Vector2(eye.x, eye.z).distance_to(CENTRE); var many := V.share() > 0.0
	for i in 2:
		var c := cars[i]; if c.out: c.step(dt); if c.state == SafariCar.PARKED: c._mark(c.real)
		if c.out and c.state != SafariCar.PARKED and (not c.real or c.middle().distance_to(CENTRE) > 230.0 and V.hidden_from_view(c.position)): c._mark(false); c._show(false); c.out = false; for f in folk: if f.car == c: f.car = null; f.n = null; f.go = "gone"
	if far > 620.0: 
		if _here: _off()
		return
	var lit := []; for i in 4: var there := folk.filter(func(f: Dictionary) -> bool: return f.inside == i); lit.append(0.0 if state == EMPTY or not many else 1.0 if state == PANIC and not there.is_empty() else 0.16 if sleeping() else 0.55 if day.hour > 17.0 else 0.35)
	site.step(dt, day.hour, lit, state != EMPTY and many)
	if _here and (far > FAR or not many): _off()
	elif not _here and far < NEAR and many:
		if state == EMPTY and day.days - _gone_at > 0.4: _fresh()
		_arrive()
	if not _here: return
	if state == EMPTY and day.days - _gone_at > 0.6 and _lp().distance_to(CENTRE) > 130.0 and V.hidden_from_view(site.v3(CENTRE)): _clear(); _fresh(); _arrive()
	_t += dt; _saw -= dt
	if _tick % 6 == 0: _watch(0.1)
	for f in folk: _one(f, dt)
	if _tick % 6 == 0: Lion.runners.camp = folk.filter(func(f: Dictionary) -> bool: return f.n != null and f.car == null and f.go in ["car", "tent", "run"]).map(func(f: Dictionary) -> Vector2: return f.p)
	_cars(dt); _noises(dt)
	if _bite > 0.0: _bite -= dt; lion.rig.feed = maxf(lion.rig.feed, smoothstep(0.0, 0.35, _bite) * smoothstep(1.9, 1.5, _bite)); lion.rig.chewing = true; lion.speed = minf(lion.speed, 0.4)
## He went away: whatever happened, the next time they are back at their fire, unless they really left.
func _off() -> void:
	var left := cars.any(func(c: SafariCar) -> bool: return not c.out or c.state != SafariCar.PARKED); _clear()
	if state == EMPTY: return
	if left: _gone_at = day.days; _fresh(); _empty()
	else: var s := stolen; _fresh(); stolen = s; if s: site.tip()

# ---------------------------------------------------------------- what they notice
func _watch(dt: float) -> void:
	if state == EMPTY: return
	var here := _lp(); var d := here.distance_to(CENTRE); var top := 0.0; var who := {}; var ls: Array = get_tree().get_nodes_in_group("lions").filter(func(l: Lion) -> bool: return l.visible and Vector2(l.position.x, l.position.z).distance_to(CENTRE) < 70.0)
	for f in folk:
		if f.n == null or f.inside >= 0 or f.car != null: f.see = 0.0; continue
		var much := 0.0; var close := INF; for l: Lion in ls: much = maxf(much, _notices(f, l)); close = minf(close, f.p.distance_to(Vector2(l.position.x, l.position.z)))
		f.see = clampf(f.see + (much * dt if much > 0.0 else -0.16 * dt), 0.0, 1.3 if close < 30.0 or state >= SEEN and close < 45.0 else maxf(0.6, f.see - 0.3 * dt)); if f.see > top: top = f.see; who = f      # far away he only makes them uneasy
	if d < 16.0 and state <= UNEASY and lion.visible: _in += dt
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
			if near < 6.5 or _nerve <= 0.0: panic()
			elif _quiet > 14.0 and near > 26.0: _calm()
		PANIC:
			if not folk.any(func(f: Dictionary) -> bool: return f.id != "w" and (f.inside >= 0 or f.n != null and f.go != "gone" and (f.car == null or f.car.state == SafariCar.PARKED))): _won(); return
			_quiet = _quiet + dt if d > 75.0 else 0.0; if _quiet > 14.0: _calm()
	if state < PANIC: for f in folk: if outside(f.id) and lion.rushing(f.p, 32.0) and not site.hides(f.p, here): panic(); break
	if state == UNEASY and top >= 1.0 or state == CALM and top >= 1.0: _seen(who)
## How fast this one becomes sure that there is a lion: 0 not at all. Tents and cars hide him, darkness and grass help him.
func _notices(f: Dictionary, l: Lion) -> float:
	var at := Vector2(l.position.x, l.position.z); var v: Vector2 = at - f.p; var d := v.length(); if d > 60.0: return 0.0
	var dark := 1.0 - Savanna.daylight; var by_fire := smoothstep(17.0, 8.0, at.distance_to(CENTRE)); var reach := 15.0 if l.pose > 0 else lerpf(34.0, lerpf(15.0, 8.5, world.cover(at.x, at.y)), clampf(l.rig.stalk, 0.0, 1.0)) if l.speed < 4.0 else 46.0
	reach *= lerpf(1.0, lerpf(0.5, 0.95, by_fire), dark) * lerpf(0.75, 1.0, l.size) * (1.0 + 0.08 * minf(raids, 4)); if f.id == "w": reach *= 1.35; if f.id == "n": reach *= 0.8
	var front := Vector2(-sin(f.h), -cos(f.h)).dot(v / maxf(d, 0.01)); reach *= 1.0 if front > 0.25 else 0.62 if front > -0.35 else 0.22; if f.doing == "phone": reach *= 0.6
	if f.id == "w" and dark > 0.5 and front > 0.93 and d < 20.0: reach = 24.0      # his torch
	if site.hides(f.p, at): reach = 0.0
	var ear := maxf(l.speed - 1.6, 0.0) * 2.3 * (1.0 - clampf(l.rig.stalk, 0.0, 1.0) * 0.7); reach = maxf(reach, ear)      # heavy feet behind them
	return 0.0 if d > reach else lerpf(0.45, 2.6, pow(1.0 - d / reach, 0.8))
func _seen(f: Dictionary) -> void:
	state = SEEN; _nerve = 7.5; _quiet = 0.0; var again := raids > 0 and randf() < 0.75
	for o in folk: if o.n: o.late = 0.0 if o == f else randf_range(0.25, 1.3)
	talk.emit(([["ck_him"], ["cg_back"]] if again else [{g = ["cg_norun"], h = ["ch_real"], k = ["ck_kitty"], n = ["cn_rec"], w = ["cw_who", "cg_norun"], j = ["cg_norun"]}.get(f.id, ["ch_real"]), ["cg_norun"], ["ch_real", "ck_kitty"]]), true)
func roar_heard(from: Vector3) -> void:
	if not _here or state == EMPTY: return
	var d := Vector2(from.x, from.z).distance_to(CENTRE); if d < 48.0: panic()
	elif d < 400.0 and state <= UNEASY: for f in folk: if outside(f.id): f.see = maxf(f.see, 0.32); f.late = randf_range(0.2, 1.5)
	if d >= 48.0 and d < 700.0 and state <= UNEASY and not sleeping(): talk.emit([["cp_noise1", "cg_notfrog"], ["cg_notfrog"]], true)
func _calm() -> void:
	state = CALM; _quiet = 0.0; for f in folk: f.see = 0.0; f.go = ""; f.t = 0.0; f.spot = ""
	site.stand_up(); talk.emit([["cl_shield", "ck_behind"], ["ch_never"], ["cp_hotel"], ["cg_never"], ["cj_alive"], ["cn_views"]], true)

# ---------------------------------------------------------------- everybody runs
func panic() -> void:
	if state >= PANIC or not _here: return
	var blind := state <= UNEASY; state = PANIC; _quiet = 0.0; _t = 0.0; var here := _lp(); var out_ := folk.filter(func(f: Dictionary) -> bool: return f.id != "w" and outside(f.id)); var car := cars[0] if _free(cars[0]) else cars[1] if _free(cars[1]) else null
	if blind and out_.size() > 0: note.emit("They never saw you coming")
	var cost := func(f: Dictionary) -> float: return (f.p.distance_to(car.middle()) if car else 0.0) - f.p.distance_to(here) * 0.5 - (30.0 if f.id == "g" else 0.0)
	out_.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return cost.call(a) < cost.call(b)); var seats := clampi(out_.size() - 2, 1, 5) if car and out_.size() > 2 else 0; var n := 0
	for f in out_:
		f.late = randf_range(0.0, 0.5); if f.chair >= 0: site.topple(f.chair); f.chair = -1
		if n < seats: _to_car(f, car, n); n += 1
		else: f.go = "tent"; f.goal = _tent_for(f, here)
	var k := 0; for f in out_: if f.id != "g" and k < 3: k += 1; V.cried.emit(f.n, f.n.woman, false)
	if out_.size() > 2: V.cried.emit(site.chairs[0].n, true, true)
	talk.emit([["cj_run", "cl_bags"], ["ch_wrong", "cg_car"], ["cn_channel", "cg_car"], ["ck_trousers"], ["cg_car", "cw_told"], ["cp_home"]] if out_.size() > 1 else [["cp_outside"], ["cj_breath"], ["cl_wake", "ck_five"]], true)
func _free(c: SafariCar) -> bool: return c.out and c.state == SafariCar.PARKED and c.real
func _to_car(f: Dictionary, c: SafariCar, seat: int) -> void: f.go = "car"; f.goal = cars.find(c); f.seat = seat
## The tent he can reach best without running past the lion.
func _tent_for(f: Dictionary, here: Vector2) -> int:
	var best := 0; var bs := INF
	for i in 4: var q := site.door_at(i); var s: float = f.p.distance_to(q) + 14.0 * smoothstep(9.0, 2.0, Geometry2D.get_closest_point_to_segment(here, f.p, q).distance_to(here)) + (0.0 if i == CAST[f.id][1] else 3.0) + 2.5 * _hit[i]; if s < bs: bs = s; best = i
	return best
func _won() -> void:
	raids += 1; _gone_at = day.days; state = EMPTY; for i in 4: site.door(i, true)
	note.emit("The camp is empty" + (". They left the sausages" if not stolen else "")); if life: life.tell("Chased a whole camp of tourists away." if raids == 1 else "Emptied the camp again, for the %s time." % ["second", "third", "fourth", "fifth"][mini(raids - 2, 3)] if raids < 6 else "The camp ran from him once more.")
	if _f("w").n != null: talk.emit([["cw_gone"]], false)

## He strikes: at a tent, at the cool box, or at the air behind somebody's back.
func struck() -> void:
	if not _here: return
	if _food_near(): _steal(); return
	var i := _tent_near(); if i >= 0: _rattle(i); return
	for k in 4: if site.to_tent(k, _head()) < 1.1: site.shake(k, 0.8); _play(_shake, site.tents[k].mark.position, 0.0); return
	if state < PANIC and _prey_near(): panic()
func _play(p: AudioStreamPlayer3D, at: Vector3, db: float) -> void: p.position = at; p.volume_db = db; p.pitch_scale = randf_range(0.93, 1.06); p.play()
func _steal() -> void:
	stolen = true; site.tip(); _play(_clank, site.v3(site.box_at, 0.4), 0.0); _bite = 1.9; lion.hunt.food = minf(lion.hunt.food + 0.16, 1.0); if life: life.tell("Stole the sausages out of a tourist camp.")
	for f in folk: if outside(f.id) and f.p.distance_to(site.box_at) < 16.0: f.see = maxf(f.see, 0.75)
	talk.emit([["cj_let", "ch_bacon"], ["ck_sausage", "ch_bacon"], ["ch_bacon"]], true)
func _rattle(i: int) -> void:
	site.shake(i, 1.35); _shake.stream = load("res://audio/people/shake%d.wav" % randi_range(1, 2)); _play(_shake, site.tents[i].mark.position + Vector3.UP, 2.0); _hit[i] += 1; var there := folk.filter(func(f: Dictionary) -> bool: return f.inside == i and f.id != "w")
	if there.is_empty(): return
	var asleep := state <= UNEASY; if asleep: panic()
	var loud: Dictionary = there.pick_random(); V.cried.emit(site.tents[i].mark, CAST[loud.id][0].begins_with("f"), false); var say := {l = "cl_got", k = "ck_hey", p = "cp_occupied", n = "cn_bigger", j = "cj_sandwich", h = "ch_gin", g = "cg_quiet"}
	if _hit[i] < 2: talk.emit(there.map(func(f: Dictionary) -> Array: return [say[f.id]]), true); return
	_hit[i] = 0; var car := cars[1] if _free(cars[1]) else cars[0] if _free(cars[0]) else null; var taken := folk.filter(func(f: Dictionary) -> bool: return f.go == "car" and car != null and cars[f.goal] == car or car != null and f.car == car).map(func(f: Dictionary) -> int: return f.seat); var n := 0      # out they come
	for f in there:
		f.inside = -1; f.p = site.door_at(i, 1.2); f.h = site.tents[i].yaw + PI; f.late = n * 0.35; f.wait = 0.0; f.doing = ""; f.see = 1.0; var seat := 0; while seat in taken: seat += 1
		if car and seat < 6: taken.append(seat); _to_car(f, car, seat)
		else: f.go = "run"
		n += 1
	_doors(); talk.emit([["cp_home"], ["ck_trousers"], ["cn_bigger"], ["cl_got"], ["ch_wrong"], ["cj_run"]], true)

# ---------------------------------------------------------------- the cars
func _cars(dt: float) -> void:
	for i in 2:
		var c := cars[i]; if not c.out or c.state != SafariCar.PARKED: continue
		var in_ := folk.filter(func(f: Dictionary) -> bool: return f.car == c); if in_.is_empty(): _leave[i] = 0.0; continue
		var late := folk.filter(func(f: Dictionary) -> bool: return f.go == "car" and f.car == null and f.goal == i); _leave[i] += dt; var driver: Array = in_.filter(func(f: Dictionary) -> bool: return f.seat == 0); var guide: bool = driver.size() > 0 and driver[0].id == "g"
		if state != PANIC: for f in in_: _get_out(f)
		if state != PANIC: continue
		if _leave[i] - dt <= 0.0 and not guide: talk.emit([["cj_manual", "ch_learn"], ["cj_manual"], ["ck_drive"]], true)
		if (late.is_empty() and _leave[i] > (1.2 if guide else 3.6)) or _leave[i] > 11.0:
			var w := V.way_on(c.middle(), c.fwd()); if w.is_empty(): _leave[i] = 5.0; continue
			for f in late: f.go = "tent"; f.goal = _tent_for(f, _lp())
			if driver.is_empty(): in_[0].seat = 0; in_[0].i = 0
			c._mark(false); c.ring = w[0]; c.at = w[1]; c.lane = 0.0; c.speed = 0.0; c._temper = 1.0; c.state = SafariCar.DRIVE; c.scare(); talk.emit([["ck_drive"], ["cl_shield", "ck_behind"], ["cn_views"], ["cj_alive"], ["ch_never"], ["cp_hotel"], ["cg_never"]], false)
func _door(c: SafariCar, seat: int) -> Vector2: var q: Vector3 = c.global_transform * Vector3(1.3 if seat % 2 == 0 else -1.3, 0, [-0.35, -0.35, 0.6, 0.6, 1.5, 1.5][seat]); return Vector2(q.x, q.z)
func _get_in(f: Dictionary, c: SafariCar) -> void: f.car = c; f.go = ""; f.i = f.seat; f.up = false; f.yaw = 0.0; f.k = 0.0; f.thing = "camera"; c.crew.append(f); c.take_in(f)
func _get_out(f: Dictionary) -> void: var c: SafariCar = f.car; f.p = _door(c, f.seat); c.crew.erase(f); f.n.reparent(V, false); f.car = null; f.go = ""; f.doing = ""; f.spot = ""

# ---------------------------------------------------------------- one of them
func _one(f: Dictionary, dt: float) -> void:
	if f.car != null or f.go == "gone" or state == EMPTY and f.id != "w": return
	if f.inside >= 0:
		if f.id == "w":
			if state == EMPTY and _lp().distance_to(site.door_at(3)) > 26.0 or state != PANIC and _lp().distance_to(CENTRE) > 45.0: _come_out(f)
		elif state <= UNEASY and _tick % 40 == 0 and _want(f.id) != "T": f.late -= 0.67; if f.late <= 0.0: _come_out(f)
		return
	if f.n == null:
		f.wait -= dt; if f.wait > 0.0: return
		f.n = V.someone(f.who); f.n.reparent(V, false); f.n.rotation = Vector3.ZERO; f.doing = ""; f.hold = ""; f.n.hold("spear" if f.id == "w" else "")
	f.t -= dt; f.late -= dt; var here := _lp(); var away: Vector2 = f.p - here; var d := away.length(); var goal: Vector2 = f.p; var pace := 0.0; var what := ""; var yaw: float = f.h; var there := true; var chair := -1
	if f.id == "w": var g: Array = _guard(f, here, d); goal = g[0]; pace = g[1]; what = g[2]; yaw = g[3]
	elif f.go == "car":
		var c := cars[f.goal]; if not _free(c): f.go = "tent"; f.goal = _tent_for(f, here); return
		goal = _door(c, f.seat); pace = 4.9 if f.late <= 0.0 else 0.0; if f.p.distance_to(goal) < 0.4: _get_in(f, c); return
	elif f.go == "tent":
		goal = site.door_at(f.goal, 4.2 if f.p.distance_to(site.door_at(f.goal, 4.2)) > 1.0 and site.to_tent(f.goal, f.p) > 0.2 else 1.6); pace = 4.8 if f.late <= 0.0 else 0.0
		if f.p.distance_to(site.door_at(f.goal, 1.6)) < 0.5: _hide(f, f.goal); return
	elif f.go == "run":
		var w: Vector2 = (OUT * 0.8 + away.normalized()).normalized(); goal = f.p + w * 8.0; pace = 5.2; if f.p.distance_to(CENTRE) > 75.0 and (d > 40.0 or V.hidden_from_view(f.n.position)): V.give_back(f.n); f.n = null; f.go = "gone"; return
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
	if pace > 0.0 and f.p.distance_to(goal) > 0.05: _walk(f, goal, pace, dt, state == SEEN and f.id != "w" or f.get("back", false), yaw)
	else:
		f.h = lerp_angle(f.h, yaw, 1.0 - exp(-3.5 * dt)); if what == "": what = "stand"
		f.chair = chair if what == "sit" else -1; _act(f, what); f.pace = 0.0
	_place(f, dt)
	if _tick % 12 == 0: _eyes(f, d)
func _hold(f: Dictionary) -> void: f.pace = 0.0; _place(f, 0.0)
func _act(f: Dictionary, what: String) -> void:
	if f.id != "w":
		var th: String = f.thing if what in ["photo", "binoculars", "phone", "stand", "point"] and f.chair < 0 else ""; if what == "photo" and th == "": th = "phone"
		if th != f.hold: f.hold = th; f.n.hold(th)
	if what == f.doing: return
	f.doing = what; f.n.act(what, 0.25 if what == "run" else 0.5)
func _walk(f: Dictionary, goal: Vector2, pace: float, dt: float, back: bool, yaw: float) -> void:
	var to: Vector2 = goal - f.p; var d := to.length(); var w := to / maxf(d, 0.01); if d > 2.4 and site.floor_at(f.p) - world.ground(f.p.x, f.p.y) < 0.05: w = (w + world.avoid(f.p, w, pace)).normalized()
	if f.go in ["car", "run", "tent"]: var o: Vector2 = f.p - _lp(); if o.length() < 5.0 and o.length() > 0.1: w = (w + o.normalized() * (1.0 - o.length() / 5.0) * 1.4).normalized()
	f.p += w * minf(pace * dt, d); f.h = lerp_angle(f.h, yaw if back else atan2(-w.x, -w.y), 1.0 - exp(-8.0 * dt)); f.pace = pace; f.chair = -1; _act(f, "run" if pace > 3.0 else "walk")
func _place(f: Dictionary, dt: float) -> void:
	var by: Vector2 = f.p - _lp(); if dt > 0.0 and by.length() < 1.3 and not lion.cub: f.p += (by.normalized() if by.length() > 0.05 else Vector2.RIGHT) * minf(1.3 - by.length(), 5.0 * dt)      # out of his way
	f.n.pace = f.pace; f.n.position = Vector3(f.p.x, site.floor_at(f.p), f.p.y); f.n.rotation.y = f.h; if _tick % 6 == 0: f.n.feet(world)
func _eyes(f: Dictionary, d: float) -> void:
	if (state == SEEN or state == UNEASY and f.see > 0.2 or f.id == "w" and state == PANIC) and f.late <= 0.0 and d < 70.0: f.n.look_at_point(lion.global_position + Vector3.UP * 0.8); return
	if f.chair >= 0 and randf() < 0.05: var o: Dictionary = folk.pick_random(); if o != f and o.n != null and o.car == null and o.inside < 0 and o.p.distance_to(f.p) < 7.0: f.n.look_at_point(o.n.global_position + Vector3.UP * 1.2)
	elif randf() < 0.03 or state == PANIC: f.n.look_away()
func _hide(f: Dictionary, i: int) -> void:
	f.inside = i; f.go = ""; f.late = randf_range(0.0, 8.0); if f.n: V.give_back(f.n); f.n = null
	site.door(i, false); _play(_zip, site.tents[i].mark.position, 0.0 if state == PANIC else -8.0); if state == PANIC: talk.emit([["cp_outside"], ["cj_breath"]], false)
func _come_out(f: Dictionary) -> void: f.p = site.door_at(f.inside, 1.6); f.h = site.tents[f.inside].yaw + PI; f.inside = -1; f.wait = 0.0; f.doing = ""; f.spot = "" if f.id != "w" else f.spot; f.late = 0.0; f.see = 0.0; _doors()
## The watchman: round the tents at night with his torch, by the road in the daytime. He shouts at the lion and stands his ground for a while.
func _guard(f: Dictionary, here: Vector2, d: float) -> Array:
	var face := atan2(f.p.x - here.x, f.p.y - here.y); f.back = false
	if state == PANIC or state == SEEN:
		if state == PANIC and (d < 7.5 or f.go == "tent") and _t > 1.5:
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
func _noises(dt: float) -> void:
	var w := _f("w"); var night := Savanna.daylight < 0.5; _torch.visible = night and w.n != null and w.inside < 0
	if _torch.visible: var aim: float = w.h + (0.35 * sin(_tick * 0.018) if state <= UNEASY and w.see < 0.25 else 0.0); _torch.position = Vector3(w.p.x, site.floor_at(w.p) + 1.25, w.p.y) + Vector3(-sin(aim), 0, -cos(aim)) * 0.35; _torch.rotation = Vector3(-0.13, aim, 0)
	if _tick % 15: return
	var close := lion.position.distance_to(site.v3(CENTRE)); if close < 60.0 and not _crackle.playing: _crackle.position = site.v3(CENTRE, 0.3); _crackle.volume_db = 13.0; _crackle.play(randf() * 9.0)
	elif close > 65.0: _crackle.stop()
	var z := sleeping() and close < 45.0; if z and not _snore.playing: _snore.position = site.tents[2].mark.position + Vector3.UP * 0.5; _snore.volume_db = 2.0; _snore.play(randf() * 9.0)
	elif not z and _snore.playing: _snore.stop()
