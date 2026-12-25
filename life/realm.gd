class_name Realm
extends Node
## The long road, for those who want it: one pride's land after another, until the whole park is yours. And who walks it with you.
var prides: Prides; var life: Life; var lion: Lion; var world: Savanna; var herds: Array[Herd] = []; var day: Daytime
var allies: Array[Ally] = []
var crowned := false              # the whole park has been yours once
var beyond := false               # and the wild land too
var lost := 0                     # lands that slipped away
var _asked := -1.0                # when the last lone male came by
var _told := {}
signal note(text: String)
signal crown(all: bool)
const MOST := 2
const FADES := 0.16               # scent lost in a day nobody walks there

func lands(park := true) -> Array: return prides.list.filter(func(p: Pride) -> bool: return not p.nomads and p.park == park)
func held(park := true) -> int: return lands(park).filter(func(p: Pride) -> bool: return p.yours).size() + int(park and not prides.taken)
func total(park := true) -> int: return lands(park).size() + int(park)
func _ready() -> void:
	if _asked < 0.0: _asked = day.days + 0.25
## A pride's strength against yours, in words.
func odds(p: Pride) -> String:
	var e := p.might() / maxf(prides.our_might(lion.position), 0.05); return "Weaker than you" if e < 0.72 else "Your match" if e < 1.12 else "Stronger than you" if e < 1.9 else "Too strong for you alone"
var _seen := -1.0
func _physics_process(_dt: float) -> void:
	if life == null or life.over or not prides.is_inside_tree() or Engine.get_physics_frames() % 15: return
	if _seen < 0.0: _seen = day.days
	var d := maxf(day.days - _seen, 0.0); _seen = day.days; pass_time(d, 1.0); _lone_male()
	for a in allies.duplicate(): if a.me.health <= 0.0: _falls(a)
	if not crowned and held() == total(): crowned = true; life.tell("The whole park belongs to %s." % life.his_name); crown.emit(false)
	elif crowned and not beyond and held() == total() and held(false) == total(false): beyond = true; life.tell("%s holds the open land too, down to the last hills." % life.his_name); crown.emit(true)
## Scent fades where nobody of the family walks. First a warning, and much later strangers move in.
func pass_time(d: float, how: float) -> void:
	var here := Vector2(lion.position.x, lion.position.z)
	for p: Pride in prides.list:
		if p.nomads or not p.yours: continue
		if how == 1.0 and here.distance_to(p.centre) < p.radius: p.scent = minf(p.scent + d * 6.0, 1.0)
		else: p.scent -= d * FADES * how * (0.5 if p.kin != "" else 1.0) / (1.0 + 0.5 * allies.size())
		if p.scent < 0.35 and not _told.get(p.name, false): _told[p.name] = true; note.emit("Your scent on the land of the %s is old. Go there and mark it (L)" % p.name)
		elif p.scent > 0.6: _told[p.name] = false
		if p.scent <= 0.0: _slips(p)
	for a in allies: a.age += d / Life.DAYS_PER_YEAR; a.me.health = minf(a.me.health + d / 2.5, 1.0) if a.me.health > 0.0 else 0.0; if absf(a.age - a.get_meta("look", -9.0)) > 0.08: dress(a)
	for a in allies.duplicate(): if a.age > 14.2: life.tell("%s dies of old age." % a.called); note.emit("%s has died of old age" % a.called); _drop(a)
func _slips(p: Pride) -> void:
	lost += 1; p.yours = false; p.scent = 1.0; p.kin = ""; p.shaken = false; p.cards = p.cards.filter(func(c: Dictionary) -> bool: return not c.get("kin", false))
	for i in clampi(p.rank - 1, 1, 3): p.cards.push_front({male = true, age = randf_range(4.2, 7.0), hp = 1.0, genes = Genes.wild(), name = Life.SONS.pick_random()})
	if p.cards.all(func(c: Dictionary) -> bool: return c.male): p.cards.append({male = false, age = 4.0, hp = 1.0, genes = Genes.wild(), name = Life.DAUGHTERS.pick_random()})
	life.tell("Strange males settle on the land of the %s." % p.name); note.emit("Strange males have settled on the land of the %s" % p.name)
## A grown daughter does not go far. She holds land you have won, or settles where you drove a pride back.
func settle(c: Cub) -> Pride:
	var best: Pride = null; var bd := INF
	for p: Pride in prides.list:
		if p.nomads or p.kin != "" or not (p.yours or p.shaken and not life.male): continue
		var d := p.centre.length() + (0.0 if not p.yours else 4000.0 if not life.male else 0.0); if d < bd: bd = d; best = p
	if best == null: return null
	best.kin = c.called; best.cards.append({male = false, age = c.age, hp = 1.0, genes = c.me.genes, name = c.called, scars = c.me.scars, kin = true})
	if not best.yours: prides._won(best)
	best.scent = 1.0; return best
# ---------------------------------------------------------------- those who go with you
func brothers() -> Array: return allies.filter(func(a: Ally) -> bool: return a.joined and a.me.health > 0.0)
func dress(a: Ally) -> void: var l := a.me; a.set_meta("look", a.age); l.set_size(Life.size_at(a.age, true) * Life.frame(l.genes)); l.rig.set_age(a.age, true); l.hunt.power = 0.8 * Life.vigour_at(a.age)
func add(d: Dictionary, at: Vector3, joined := true) -> Ally:
	var l := Lion.new(); l.position = at; l.auto = {x = 0.0}; prides.get_parent().add_child(l); l.genes = Genes.read(d.genes); l.scars = d.get("scars", []); l.rig.show_scars(l.scars); l.set_male(true); l.voice = 0.97; l.health = d.get("hp", 1.0); l.hunt.food = 0.9; l.hunt.water = 0.9; l._safe = at
	var a := Ally.new(); a.me = l; a.boss = lion; a.realm = self; a.world = world; a.called = d.name; a.age = d.age; a.son = d.get("son", false); a.joined = joined; a.slot = allies.size(); l.mind = a; l.set_meta("called", a.called if joined else ""); allies.append(a); prides.get_parent().add_child(a); dress(a)
	l.swiped.connect(prides._land_blow.bind(l)); if joined: _trust(a)
	return a
func _trust(a: Ally) -> void: a.joined = true; a.me.set_meta("called", a.called); for h in herds: if not h.lions.has(a.me): h.lions.append(a.me)
func _drop(a: Ally) -> void:
	allies.erase(a); for h in herds: h.lions.erase(a.me)
	a.me.queue_free(); a.queue_free(); for i in allies.size(): allies[i].slot = i
func _falls(a: Ally) -> void:
	allies.erase(a); for h in herds: h.lions.erase(a.me)
	life.tell("%s falls beside %s." % [a.called, life.his_name]); note.emit("%s is dead" % a.called); a.me.pose = 2; a.me.auto = {x = 0.0}; var l := a.me; a.queue_free(); l.mind = null
	get_tree().create_timer(90.0, false).timeout.connect(func() -> void: if is_instance_valid(l): l.queue_free())
## Now and then a young male with no pride comes by. Two hold more land than one, and both know it.
func _lone_male() -> void:
	var q: Ally = null; for a in allies: if not a.joined: q = a
	if q:
		if day.days - _asked > 0.9 or not life.male: if Vector2(q.me.position.x - lion.position.x, q.me.position.z - lion.position.z).length() > 60.0: _drop(q); _asked = day.days + 2.5
		return
	if not life.male or allies.size() >= MOST or life.age > 9.5 or day.days < _asked or prides.hostile() or prides.fight_t > 0.0 or lion.hunt.state != Hunt.NONE or allies.size() >= 1 and held() < 4: return
	var here := Vector2(lion.position.x, lion.position.z); var cam := lion.get_viewport().get_camera_3d()
	for i in 12:
		var p := here + Vector2.from_angle(randf() * TAU) * randf_range(75.0, 120.0); if not Savanna.inside(p, 40.0) or Savanna.pool_dist(p) < 24.0 or not world.is_free(p, 2.0) or prides.list.any(func(o: Pride) -> bool: return not o.nomads and not o.yours and p.distance_to(o.centre) < o.radius): continue
		if cam and cam.is_position_in_frustum(Vector3(p.x, world.ground(p.x, p.y) + 0.7, p.y)): continue
		var used := [life.his_name] + allies.map(func(a: Ally) -> String: return a.called); var nm: String = Life.SONS.filter(func(s: String) -> bool: return not s in used).pick_random(); var age := clampf(life.age + randf_range(-0.6, 0.5), 3.0, 6.5)
		add({name = nm, age = age, genes = Genes.wild(), scars = Scars.wild(age, true)}, Vector3(p.x, world.ground(p.x, p.y) + 0.1, p.y), false); _asked = day.days; note.emit("A young male without a pride is watching you. Go to him slowly"); return
	_asked = day.days + 0.05
func offer() -> Ally:
	for a in allies: if not a.joined and lion.speed < 0.8 and a.me.position.distance_to(lion.position) < 6.5: return a
	return null
func stranger() -> Ally:
	for a in allies: if not a.joined: return a
	return null
func join(a: Ally) -> void: _trust(a); a.me.answer(1.0); life.tell("%s and %s go together from now on." % [life.his_name, a.called]); note.emit("%s goes with you now. He will fight beside you" % a.called)
## A grown son may stay, when there is room for him.
func keep_son(c: Cub) -> bool:
	if not life.male or brothers().size() >= MOST: return false
	var q := stranger(); if q: _drop(q)
	add({name = c.called, age = c.age, genes = c.me.genes, scars = c.me.scars, son = true}, c.me.global_position); return true
func leap(d: float) -> void:
	_seen = day.days; pass_time(d, 0.3); _asked = maxf(_asked, day.days + 0.1); var q := stranger(); if q: _drop(q)
	for a in allies: a.me.health = 1.0; life._set_down(a.me, Vector2(lion.position.x, lion.position.z), 5.0)
## The next of the family takes over: grown brothers stand by him, and land that nobody walked meanwhile is fading.
func inherit(years: float, sons: Array) -> void:
	_told.clear(); _seen = day.days; var q := stranger(); if q: _drop(q)
	if not life.male: for a in allies.duplicate(): _drop(a)
	for a in allies.duplicate(): a.age += years; if a.age > 13.5: _drop(a)
	for s: Dictionary in sons: if life.male and allies.size() < MOST: add(s, lion.global_position + Vector3(2.0 + allies.size() * 2.0, 0.3, 2.0))
	for p: Pride in prides.list.duplicate(): if p.yours: p.scent = minf(p.scent, 0.75) - years * 0.10; if p.scent <= 0.0: _slips(p)
	for a in allies: life._set_down(a.me, Vector2(lion.position.x, lion.position.z), 5.0)
func to_dict() -> Dictionary: return {crowned = crowned, beyond = beyond, lost = lost, asked = _asked, allies = allies.map(func(a: Ally) -> Dictionary: return {name = a.called, age = a.age, genes = a.me.genes, scars = a.me.scars, son = a.son, hp = a.me.health, joined = a.joined, x = a.me.position.x, y = a.me.position.y, z = a.me.position.z})}
func from_dict(d: Dictionary) -> void:
	for a in allies.duplicate(): _drop(a)
	_told.clear(); _seen = day.days; crowned = d.get("crowned", false); beyond = d.get("beyond", false); lost = int(d.get("lost", 0)); _asked = d.get("asked", day.days + 0.25)
	for q: Dictionary in d.get("allies", []): add(q, Vector3(q.x, q.y + 0.1, q.z), q.get("joined", true))
