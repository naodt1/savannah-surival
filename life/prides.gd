class_name Prides
extends Node
## All the other lions: who holds which land, strange males who come for yours, roaring, and fights.
const HOME := Vector2(-15, 5)      # the middle of your own land
const REACH := 185.0
const GATE := Savanna.DEN + Savanna.DEN_OUT * 11.0
const POOL := 5
var lion: Lion; var mate: Mate; var life: Life; var day: Daytime; var world: Savanna; var herds: Array[Herd] = []; var crocs: Array[Crocodile] = []
var list: Array[Pride] = []
var marks: Array[float] = [0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6]      # how fresh the scent is on each stretch of your border
var hold: float:                  # how firmly your land is known to be yours
	get: return marks.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / 8.0
var sister: Mate
var _old := false
func post(i: int) -> Vector2: return HOME + Vector2.from_angle(TAU * i / 8.0) * REACH * 0.86
func stretch(p: Vector2) -> int: return posmod(roundi((p - HOME).angle() / (TAU / 8.0)), 8)
func weakest() -> int:
	var b := 0; for i in 8: if marks[i] < marks[b]: b = i
	return b
func fresh(x: float) -> void: for i in 8: marks[i] = clampf(marks[i] + x, 0.0, 1.0)
func on_border(p: Vector2) -> bool: return absf(p.distance_to(HOME) - REACH * 0.88) < REACH * 0.22
func can_mark() -> bool: var p := Vector2(lion.position.x, lion.position.z); return is_inside_tree() and Options.v.tips and not taken and on_border(p) and marks[stretch(p)] < 0.7
## Leaving scent. Males do most of it in nature, but any lion can.
func mark_here() -> void:
	if not is_inside_tree() or lion.hunt.state != Hunt.NONE or not lion.is_on_floor(): return
	if lion.speed > 1.8: note.emit("Slow down to leave your scent"); return
	var p := Vector2(lion.position.x, lion.position.z); lion.rig.mark = 1.0; lion.pose = 0
	for q in list: if q.yours and p.distance_to(q.centre) < q.radius: q.scent = 1.0; note.emit("Your scent is fresh on the land of the %s" % q.name); return
	if not on_border(p): note.emit("Your scent is left. Your border is further %s" % ("out" if p.distance_to(HOME) < REACH else "back")); return
	var i := stretch(p); marks[i] = 1.0; var n := marks.filter(func(m: float) -> bool: return m > 0.5).size()
	note.emit("Border marked. Fresh stretches: %d of 8" % n)
var next := 1.4                   # the day strange males come again
var taken := false                # strangers have your lioness and your den
var bearing := Vector2.ZERO; var bearing_t := 0.0      # where strangers were last heard
var fight_t := 0.0
var _spare: Array[Lion] = []
var _near: Pride
var _seen := -1.0; var _inside: Pride; var _far_roar := 20.0; var _ear: AudioStreamPlayer3D
signal note(text: String)
signal ground(name: String, text: String)
signal clash(p: Pride)            # a fight has begun
signal beat(p: Pride)             # they gave way
signal took(p: Pride)             # their land is yours
signal slew(own: bool)            # a rival is dead, by your own paw or one of your family

func _ready() -> void:
	add_to_group("prides"); _seen = day.days; process_physics_priority = -6
	for i in POOL:
		var l := Lion.new(); l.position = Vector3(0, 60, 700); l.auto = {x = 0.0}; add_child(l); l.hunt.tame = true; l.side = 1; _park(l)
	for l in [lion, mate.me if mate else null, sister.me if sister else null]: if l: l.swiped.connect(_land_blow.bind(l))
	for l in _spare: l.swiped.connect(_land_blow.bind(l))
	_ear = AudioStreamPlayer3D.new(); _ear.stream = load("res://audio/bout.wav"); _ear.unit_size = 34.0; _ear.attenuation_filter_cutoff_hz = 900.0; add_child(_ear)
	if list.is_empty(): _settle()
func _park(l: Lion) -> void: l.remove_from_group("lions"); l.visible = false; l.process_mode = Node.PROCESS_MODE_DISABLED; l.collision_layer = 0; l.global_position = Vector3(0, -200, 0); _spare.append(l)
func _settle() -> void:
	var sons := Life.SONS.duplicate(); sons.shuffle(); var girls := Life.DAUGHTERS.duplicate(); girls.shuffle(); var n := 0
	for q in LANDS:
		var p := Pride.new(); n += 1; p.land = self; p.id = n; p.rank = q[4]; p.park = n <= PARK; p.name = q[0]; p.centre = q[1]; p.radius = q[2]; p.at = p.centre + Vector2.from_angle(randf() * TAU) * 50.0; p.goal = p.at
		for c in q[3]:
			var g := Genes.wild(); if c[0]: g.dark = clampf(g.dark * 0.6 + 0.12 * p.rank, 0.0, 1.0); g.build = clampf(g.build * 0.6 + 0.12 * (p.rank - 2), -1.0, 1.0)      # the strongest have the darkest manes
			if (sons if c[0] else girls).is_empty(): (sons if c[0] else girls).append_array(Life.SONS if c[0] else Life.DAUGHTERS)
			p.cards.append({male = c[0], age = c[1], hp = 1.0, genes = g, name = (sons if c[0] else girls).pop_back()})
		list.append(p)
## Every pride: name, middle of its land, how far it reaches, [male, age] of each lion, and how hard it is to beat. First those of the park, then the wild ones.
const PARK := 8
const LANDS := [
	["Kusini pride", Vector2(60, 430), 185.0, [[true, 9.6], [false, 7.0], [false, 5.0], [false, 3.2]], 1],                              # one old male
	["Magharibi pride", Vector2(-640, 170), 205.0, [[true, 5.2], [false, 6.0], [false, 4.0]], 2],                                     # the west: one in his prime
	["Croton pride", Vector2(-400, -270), 180.0, [[true, 3.3], [true, 3.5], [false, 5.5], [false, 3.4]], 2],                           # two young brothers in thick bush
	["Ziwa pride", Vector2(330, 60), 205.0, [[true, 6.0], [true, 7.5], [false, 5.0], [false, 8.0], [false, 3.5]], 3],                  # the great dam
	["Jiji pride", Vector2(80, -760), 235.0, [[true, 5.4], [true, 6.2], [false, 4.4], [false, 6.5], [false, 3.3]], 3],                 # along the city fence
	["Msitu pride", Vector2(-870, -620), 250.0, [[true, 7.0], [true, 6.4], [false, 6.0], [false, 4.5], [false, 3.6]], 4],              # the forest
	["Tambarare pride", Vector2(870, -190), 245.0, [[true, 4.8], [true, 5.0], [true, 5.3], [false, 5.0], [false, 4.0]], 4],            # the open plain
	["Mbagathi brothers", Vector2(650, 510), 215.0, [[true, 6.0], [true, 6.2], [true, 6.5], [false, 5.0], [false, 6.0]], 5],           # three great males by the river
	["Kitengela pride", Vector2(190, 1050), 245.0, [[true, 6.2], [true, 5.8], [true, 7.0], [false, 5.0], [false, 4.2]], 5],
	["Olosho pride", Vector2(-930, 940), 240.0, [[true, 7.4], [true, 5.6], [false, 6.0], [false, 4.4], [false, 3.4]], 5],               # neighbours of the village
	["Athi pride", Vector2(900, 1100), 250.0, [[true, 6.0], [true, 6.4], [true, 6.6], [false, 5.4], [false, 4.0]], 6]]
var realm: Realm
func ours() -> Array[Lion]:
	var a: Array[Lion] = []; if life == null or not life.over: a.append(lion)
	for m in [mate, sister]: if m and not m.gone and m.me.health > 0.0: a.append(m.me)
	if realm: for q in realm.brothers(): a.append(q.me)
	return a
func cub_bodies() -> Array[Lion]:
	var a: Array[Lion] = []; for c in life.cubs: if c.me.health > 0.0: a.append(c.me)
	return a
func our_might(near: Vector3) -> float:
	var s := 0.0
	for l in ours():
		var d := Vector2(l.position.x - near.x, l.position.z - near.z).length(); if d > 140.0 and l != lion: continue
		s += (1.0 if l.male else 0.6) * (1.0 + 0.16 * float(l.genes.build)) * l.vigour * lerpf(0.4, 1.0, life.health if l == lion else l.health)
	return s
func at_home(p: Vector2) -> bool: return p.distance_to(HOME) < REACH or list.any(func(q: Pride) -> bool: return q.yours and p.distance_to(q.centre) < q.radius)
func hostile() -> Pride: return _near if _near and _near.mood in [Pride.WARN, Pride.ADVANCE, Pride.FIGHT] else null
## The strange lion you could hit now, or the nearest one in a fight.
func rival_near(p: Vector3, reach: float) -> Lion:
	var best: Lion = null; var bd := reach
	if _near: for b in _near.bodies: if b.me.health > 0.0 and b.me.position.distance_to(p) < bd: bd = b.me.position.distance_to(p); best = b.me
	return best

var quiet := false                # while a story is told, or he learns to walk, the others stay where they are
func _physics_process(dt: float) -> void:
	if life == null or life.over: return
	if quiet: _seen = day.days; _bodies(Vector2(lion.position.x, lion.position.z)); return
	var d := maxf(day.days - _seen, 0.0); _seen = day.days; bearing_t -= dt; fight_t -= dt; var here := Vector2(lion.position.x, lion.position.z); var home := here.distance_to(HOME) < REACH
	var keeper := not life.male and mate != null and not mate.gone; fresh(d * (0.30 if keeper else -0.36)); next += d * (hold - 0.5) * 0.8      # a well kept border keeps strangers away longer
	if hold < 0.3 and not _old and Options.v.tips: note.emit("Your border smells old. Strangers may come. A fresh mark (L) would keep them off")
	_old = hold < 0.3 or _old and hold < 0.45
	for p in list.duplicate(): p.step(dt, d)
	_grow_old(d)
	if Engine.get_physics_frames() % 30 == 0: for p in list: if not p.nomads and not p.yours and p.males() == 0: _won(p)      # its last male is dead: whoever killed him has the land
	if Lion.away: _bodies(Vector2(Herd.eye.global_position.x, Herd.eye.global_position.z) if Herd.eye else here); return      # seen from the drone
	_bodies(here); _borders(here); _strangers(d, dt, here)
	# hostile lions close to a cub: it runs
	if _near and _near.mood in [Pride.ADVANCE, Pride.FIGHT]:
		for l in cub_bodies(): var r := rival_near(l.position, 30.0 if l.pose != 2 else 11.0); if r: l.mind.threat = 3.0; l.mind.lions_near = true
## Months have gone by: strangers moved on, borders were kept, and the others are older too.
func leap(d: float) -> void:
	if _near: _unload(_near); _near = null
	for p in list.duplicate():
		if p.nomads: list.erase(p); continue
		p._turn_to(Pride.CALM); p.cowed = 0.0; p.at = p.centre + Vector2.from_angle(randf() * TAU) * 50.0; p.goal = p.at; p.moving = false
	for i in 8: marks[i] = maxf(marks[i], 0.55)
	_seen = day.days; next = maxf(next, day.days + randf_range(0.5, 1.2)); bearing_t = 0.0; fight_t = 0.0; _grow_old(d)
## An old lion of another pride dies in its time, and a young one takes its place.
func _grow_old(d: float) -> void:
	for p in list:
		for c in p.cards:
			c.age += d / Life.DAYS_PER_YEAR
			if c.age > 14.5 and p.bodies.is_empty(): c.age = randf_range(4.0, 5.5) if c.male else 3.0; c.hp = 1.0; c.genes = Genes.wild(); c.erase("scars"); c.name = (Life.SONS if c.male else Life.DAUGHTERS).pick_random()
## Only the closest group has bodies.
func _bodies(here: Vector2) -> void:
	if _near and (not list.has(_near) or _near.at.distance_to(here) > 235.0 and _near.mood == Pride.CALM or _near.at.distance_to(here) > 300.0): _unload(_near); _near = null
	if Engine.get_physics_frames() % 20: return
	var best := _near; var bd := 190.0 if _near == null else _near.at.distance_to(here) - 60.0
	if _near == null or _near.mood == Pride.CALM:
		for p in list: var q := p.at.distance_to(here) - (50.0 if p.nomads else 0.0); if p != _near and p.cards.size() and q < bd: bd = q; best = p
	if best != _near and _near: _unload(_near)
	_near = best
	if _near and _near.bodies.size() < mini(_near.cards.size(), POOL) and _spare.size(): _give_body(_near)
## Where a male without a lioness should look: a pride close by, and rather one with a single male. Null once he has company.
func chance() -> Pride:
	if life == null or not life.male or life.here(1) or life.here(2): return null
	var here := Vector2(lion.position.x, lion.position.z); var best: Pride = null; var bd := INF
	for p in list:
		if p.nomads or not p.park or not p.cards.any(func(c: Dictionary) -> bool: return not c.male and not c.get("kin", false)): continue
		var d := p.at.distance_to(here) + 260.0 * maxf(p.males() - 1, 0.0); if d < bd: bd = d; best = p
	return best
## A new life as a male begins in sight of one: three lionesses, and an old male who will not go without a fight.
func first_chance() -> Pride:
	var p: Pride = null
	for q in list: if q.name == "Kusini pride" and not q.yours: p = q
	if p == null: return null
	if _near: _unload(_near); _near = null
	for c in p.cards: if c.male: c.genes = Genes.read(c.get("genes")); c.genes.build = -0.2; c.age = 11.6; c.hp = 0.9; c.scars = Scars.wild(12.4, true)
	p.at = Vector2(112, 412); p.goal = p.at; p.moving = false; p._wait = 300.0; p.met = true; p.seen = true; p.duel = true; _inside = p
	var best := p.at + Vector2(-70, -70); var bs := INF; var h0 := world.ground(p.at.x, p.at.y)
	for i in 72:
		var q := p.at + Vector2.from_angle(i * TAU / 72.0) * 98.0; if not world.is_free(q, 3.0) or Savanna.pool_dist(q) < 22.0: continue
		var s := Savanna.pool_dist(q) + absf(world.ground(q.x, q.y) - h0) * 6.0; if s < bs: bs = s; best = q
	var v := p.at - best; lion.global_position = Vector3(best.x, world.ground(best.x, best.y) + 0.05, best.y); lion.heading = atan2(-v.x, -v.y); lion.rotation.y = lion.heading; lion.speed = 0.0; lion.velocity = Vector3.ZERO; lion._safe = lion.global_position; lion.rig.reset_pose()
	return p
func _give_body(p: Pride) -> void:
	var used := p.bodies.map(func(b: Rival) -> Dictionary: return b.card); var card: Dictionary
	for c in p.cards: if not used.any(func(u: Dictionary) -> bool: return is_same(u, c)): card = c; break
	if card.is_empty(): return
	var l: Lion = _spare.pop_back(); var i := p.bodies.size(); var q := p.at + Vector2.from_angle(i * 2.4 + 0.6) * (3.0 + i * 1.7)
	for k in 20:
		if world.is_free(q, 1.0): break
		q += Vector2.from_angle(k * 1.3) * 1.5
	l.process_mode = Node.PROCESS_MODE_INHERIT; l.visible = true; l.collision_layer = 4; l.add_to_group("lions"); l.global_position = Vector3(q.x, world.ground(q.x, q.y) + 0.1, q.y); l._safe = l.global_position; l.velocity = Vector3.ZERO; l.speed = 0.0; l.fight.reset(); l.heading = randf() * TAU; l.rotation.y = l.heading; l.stamina = 1.0; l.winded = false; l._stagger = 0.0
	card.genes = Genes.read(card.get("genes")); l.genes = card.genes; if not card.has("scars"): card.scars = Scars.wild(card.age, card.male)
	l.scars = card.scars; l.rig.show_scars(l.scars); l.set_male(card.male); l.set_size(Life.size_at(card.age, card.male) * Life.frame(l.genes)); l.rig.set_age(card.age, card.male); l.voice = 0.94 if card.male else 1.16; l.health = card.hp; l.pose = 0; l.rig.lie = 0.0; l.rig.sit = 0.0; l.side = p.id; l.hunt.food = 0.8; l.hunt.water = 0.8; l.rig.reset_pose()
	var r := Rival.new(); r.me = l; r.group = p; r.world = world; r.card = card; r.slot = i; l.mind = r; p.bodies.append(r); add_child(r)
	for h in herds: h.lions.append(l)
func _unload(p: Pride) -> void:
	for b in p.bodies:
		b.card.hp = b.me.health; b.me.mind = null; for h in herds: h.lions.erase(b.me)
		_park(b.me); b.queue_free()
	p.bodies.clear(); p.cards = p.cards.filter(func(c: Dictionary) -> bool: return c.hp > 0.0 and not c.get("out", false)); _fallen(p)
func _fallen(p: Pride) -> void:
	if p.cards.is_empty() and p.nomads: list.erase(p)
	if not p.nomads and not p.yours and p.males() == 0: _won(p)
## One of them is no longer with its group.
func release(r: Rival) -> void:
	var p := r.group; p.cards = p.cards.filter(func(c: Dictionary) -> bool: return not is_same(c, r.card)); p.bodies.erase(r); r.me.mind = null; for h in herds: h.lions.erase(r.me)
	_park(r.me); r.queue_free()
func _won(p: Pride) -> void:
	p.yours = true; p.duel = false; p.scent = 1.0; p.shaken = false; p.cowed = 0.0; p._turn_to(Pride.CALM); p.goal = p.at; p.moving = false; fight_t = 0.0; for b in p.bodies: if b.card.male: b.card.out = true
	p.cards = p.cards.filter(func(c: Dictionary) -> bool: return not c.male or p.bodies.any(func(b: Rival) -> bool: return is_same(b.card, c)))
	if life.male and p.cards.any(func(c: Dictionary) -> bool: return not c.male): get_tree().create_timer(4.0, false).timeout.connect(func() -> void: note.emit("Its lionesses are watching you. Walk up to one and press B to choose her"))
	life.tell("%s takes the land of the %s." % [life.his_name, p.name]); note.emit("The land of the %s is yours. %s" % [p.name, "%d of %d in the park" % [realm.held(), realm.total()] if realm and p.park else "Out here there is no fence"]); took.emit(p)

# ---------------------------------------------------------------- what you see and hear of it
## While you stand on the land of a pride you have met: every lion of it, where it is now, males first. Empty anywhere else.
func shown() -> Array:
	var p := _inside; var a := []; if p == null or p.yours or not p.seen or not list.has(p) or not is_inside_tree(): return a
	for b in p.bodies: if b.me.health > 0.0 and not b.card.get("out", false): a.append({at = b.me.global_position, male = b.card.male, body = b.me})
	for c in p.cards:                                    # too far off to have a body yet: where it will be standing
		if c.hp <= 0.0 or c.get("out", false) or p.bodies.any(func(b: Rival) -> bool: return is_same(b.card, c)): continue
		var q := p.at + Vector2.from_angle(a.size() * 2.4 + 0.6) * (3.0 + a.size() * 1.7); a.append({at = Vector3(q.x, world.ground(q.x, q.y), q.y), male = c.male, body = null})
	a.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.male and not y.male); return a
func _borders(here: Vector2) -> void:
	if Engine.get_physics_frames() % 30: return
	var now: Pride = null
	for p in list: if not p.nomads and not p.yours and here.distance_to(p.centre) < p.radius: now = p
	if now == _inside: return
	_inside = now
	if now:
		now.met = true
		ground.emit(now.name, "You are on their land")      # who they are and how strong is for him to find out
func meet(p: Pride) -> void:
	p.seen = true
	var m := p.males(); var f := p.cards.filter(func(c: Dictionary) -> bool: return not c.male and c.hp > 0.0).size(); note.emit("%s! %s" % ["Strange males" if p.nomads else "The " + p.name, ("%s will not give way. Fight (E), or leave this land" % ("Its male" if m == 1 else "Its males")) if p.stands() and p.cowed <= 0.0 else "They have seen you. Roar (R), fight (E), or leave" if p.cowed <= 0.0 else "They remember you, and give way"])
	if life.story.is_empty() or not life.story[-1].contains(p.name): life.tell("Met %s: %d male%s, %d lioness%s." % ["strange males" if p.nomads else "the " + p.name, m, "" if m == 1 else "s", f, "" if f == 1 else "es"])
func fighting(p: Pride) -> void: clash.emit(p); fight_t = 8.0; note.emit("They attack!")
func let_go(p: Pride) -> void: if not p.nomads: note.emit("The %s let you go" % p.name)
func beaten(p: Pride) -> void:
	beat.emit(p)
	var weak := p.might() * 1.25 < our_might(lion.position)
	if not life.male and not p.nomads and not p.shaken and Vector2(lion.position.x, lion.position.z).distance_to(p.centre) < p.radius: p.shaken = true; life.tell("%s drives back the %s. A grown daughter could settle there." % [life.his_name, p.name])
	fresh(0.25); note.emit("They give way" if p.bodies.size() else "The strangers fall silent and turn away")
	life.tell("%s drives off %s." % [life.his_name, "strange males" if p.nomads else "the " + p.name])
	if p.bodies.is_empty() and p.nomads: driven_off(p)
	elif life.male and not p.nomads and p.males() == 1 and weak and Vector2(lion.position.x, lion.position.z).distance_to(p.centre) < p.radius: _won(p)      # one male alone who knows he is the weaker: he goes for good
	elif not p.nomads and p.bodies.size() and not p.bodies.any(func(b: Rival) -> bool: return b.card.male and b.might() > 0.0) and p.males() > 0 and Vector2(lion.position.x, lion.position.z).distance_to(p.centre) < p.radius:      # every male broken, on his own ground: he loses it
		for b in p.bodies: if b.card.male: b.card.beaten = int(b.card.get("beaten", 0)) + 1
		if p.bodies.all(func(b: Rival) -> bool: return not b.card.male or b.card.get("beaten", 0) >= 1): _won(p)
func driven_off(p: Pride) -> void:
	if not p.nomads or not list.has(p): return
	if p.bodies.size(): _unload(p)
	if _near == p: _near = null
	list.erase(p); next = day.days + randf_range(3.0, 6.0)
	if taken: taken = false; life.lioness_back()
func roar_from(l: Lion) -> void:
	if l.side != 0 or l.cub: return
	for q in list: if q.yours and Vector2(l.position.x, l.position.z).distance_to(q.centre) < q.radius: q.scent = minf(q.scent + (0.35 if l == lion else 0.12), 1.0)
	if l == lion and at_home(Vector2(l.position.x, l.position.z)): fresh(0.08)
	elif l.male and at_home(Vector2(l.position.x, l.position.z)): fresh(0.03)
	var helped := false; for m in [mate, sister]: if m and not m.gone and m.me.position.distance_to(lion.position) < 60.0: helped = true
	for p in list.duplicate(): p.heard(l.position, (1.35 if helped else 1.0) * (1.0 if l == lion else 0.5))

# ---------------------------------------------------------------- strange males
func _strangers(d: float, dt: float, here: Vector2) -> void:
	var g: Pride = null; for p in list: if p.nomads: g = p
	if g == null:
		if life.male and life.cubs.is_empty() and not life.here(1) and not life.here(2): next = maxf(next, day.days + 1.0)      # nobody comes to fight over a male with no pride
		if day.days >= next: arrive([1, 1, 2, 2, 3].pick_random())
		return
	var away := g.at - here; _far_roar -= maxf(dt, minf(d * 900.0, 4.0))
	if g.bodies.is_empty() and _far_roar <= 0.0 and g.mood == Pride.CALM:
		_far_roar = randf_range(35.0, 60.0); bearing = g.at; bearing_t = 25.0; var v := away.normalized() * minf(away.length(), 90.0); _ear.global_position = lion.position + Vector3(v.x, 4.0, v.y); _ear.pitch_scale = randf_range(0.88, 0.96); _ear.volume_db = lerpf(-2.0, -14.0, clampf(away.length() / 400.0, 0.0, 1.0)); _ear.play()
		if away.length() < 420.0: note.emit("Strange males roar to the %s. Answer them (R)" % ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"][wrapi(roundi(away.angle() / (TAU / 8.0)), 0, 8)]); if lion.pose == 2: lion.pose = 1
	# left alone at your den they make it theirs
	if g.at.distance_to(GATE) < 30.0 and g.mood != Pride.LEAVE:
		var guarded := here.distance_to(GATE) < 75.0
		if not guarded or taken: g.claim += d / 0.45
		if g.claim > 0.35 and not taken:
			for c in life.cubs: if c.me.position.distance_to(Vector3(GATE.x, c.me.position.y, GATE.y)) < 40.0: c.killed = "strange lions"; c.me.health = 0.0; c.gone = true
		if g.claim >= 1.0 and not taken and not guarded:
			life.lose_pride(); taken = life.male
			if not life.male:                                      # a lioness keeps her land: one of the new males stays with her
				if g.bodies.size(): _unload(g)
				if _near == g: _near = null
				list.erase(g); next = day.days + randf_range(4.0, 7.0)
func arrive(n: int) -> Pride:
	var p := Pride.new(); p.land = self; p.id = 90; p.nomads = true; p.name = "strangers"; var a := randf() * TAU; p.at = HOME + Vector2.from_angle(a) * (REACH + 130.0); p.centre = p.at; p.radius = 60.0; p.goal = GATE; _far_roar = 4.0
	for i in n: p.cards.append({male = true, age = randf_range(3.6, 8.5), hp = 1.0, genes = Genes.wild(), name = Life.SONS.pick_random()})
	list.append(p); return p

# ---------------------------------------------------------------- blows
func _land_blow(by: Lion) -> void:
	await get_tree().create_timer(LionRig.SWIPE_HITS, false).timeout
	if by.health <= 0.0 or by._stagger > 0.0 or life.over: return
	var fwd := Vector3(-sin(by.heading), 0, -cos(by.heading)); var best: Lion = null; var bd := 2.35
	for o: Lion in get_tree().get_nodes_in_group("lions"):
		if o.side == by.side or o.health <= 0.0 or is_gone(o): continue
		var v := o.position - by.position; var d := v.length(); if d < bd and (fwd.dot(v / maxf(d, 0.01)) > 0.25 or d < 0.9): bd = d; best = o
	if best == null: return
	var fresh: float = lerpf(0.55, 1.0, by.stamina)
	var harm: float = 0.036 * randf_range(0.7, 1.3) * fresh * (1.55 if by.speed > 5.0 else 1.0) * (0.6 if best.fight.state == Fight.YIELD else 1.0)
	if best.cub: best.mind.mauled(harm * 6.5 * by.vigour * Genes.strike(by.genes, by.male)); return
	by.stamina = maxf(by.stamina - 0.035, 0.0); var push := (best.position - by.position).normalized(); push.y = 0.0
	best.rig.reel(-by.rig._paw, 6.5); get_tree().call_group("dust", "puff", best.position, 1.0); by.fight.fluff(best); if by == lion or best == lion: lion.cam.kick = maxf(lion.cam.kick, 0.45)
	deal(by, best, harm, push * 1.5, false)
## Every wound one lion gives another comes through here: by paw, by teeth or on the ground.
func deal(by: Lion, best: Lion, hard: float, push: Vector3, teeth: bool) -> void:
	if life.over or best.health <= 0.0 or by.health <= 0.0 or best.side == by.side: return
	fight_t = 6.0; var harm: float = hard * by.vigour * Genes.strike(by.genes, by.male) * (1.45 if by == lion else 1.0); best.struck(push, harm, "strange lions" if by.side == 90 else "a rival pride", teeth)
	if best.side != 0 and _near and _near.mood in [Pride.CALM, Pride.WARN, Pride.ADVANCE] and not _near.yours: _near._attack()
	if best.side != 0 and best.health <= 0.0:
		var c: Dictionary = best.mind.card; c.hp = 0.0; slew.emit(by == lion); note.emit("You have killed a rival" if by == lion else "%s has killed a rival" % called(by)); life.tell("%s kills %s in a fight." % [called(by), "a strange male" if best.side == 90 else "one of the " + _near.name])
func is_gone(l: Lion) -> bool:
	for m in [mate, sister]: if m and m.gone and m.me == l: return true
	return false
func called(l: Lion) -> String: return life.his_name if l == lion else l.get_meta("called", life.her_name)
## The next generation: what the father held is still held, at first.
func inherit(years: float) -> void:
	if _near: _unload(_near); _near = null
	_inside = null; _seen = day.days; bearing_t = 0.0; fight_t = 0.0; taken = false; marks.fill(0.6); list = list.filter(func(p: Pride) -> bool: return not p.nomads); _grow_old(years * Life.DAYS_PER_YEAR)
	for p in list: p._turn_to(Pride.CALM); p.cowed = 0.0
func to_dict() -> Dictionary: return {marks = marks, next = next, taken = taken, list = list.map(func(p: Pride) -> Dictionary: return p.to_dict())}
func from_dict(d: Dictionary) -> void:
	for p in list: if p.bodies.size(): _unload(p)
	_near = null; _inside = null; _seen = day.days; bearing_t = 0.0; fight_t = 0.0; list.clear()
	if d.is_empty(): _settle(); marks.fill(0.6); next = day.days + 1.4; taken = false; return      # a save from before there were rivals
	if d.has("marks"): for i in 8: marks[i] = d.marks[i]
	else: marks.fill(d.get("hold", 0.6))
	next = d.next; taken = d.taken; for q in d.list: list.append(Pride.from_dict(q, self))
