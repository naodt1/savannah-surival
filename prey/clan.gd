class_name Clan
extends Herd
## A hyena clan: one nose, one mood. bold rises while a kill is left unchallenged.
var food: Prey
var bold := 0.0
var told := false
signal arrived
signal after(cub: Lion)
var quarry: Lion                  # a cub left alone
var _rest := 20.0                 # seconds before they try for a cub again
var _chase := 0.0
func _cubs() -> Array[Lion]:
	var a: Array[Lion] = []
	for l: Lion in get_tree().get_nodes_in_group("lions"): if l.cub and l.mind != null and is_instance_valid(l.mind) and l.health > 0.0: a.append(l)
	return a
func _wakers() -> Array[Lion]: var a := lions.duplicate(); a.append_array(_cubs()); return a
## How far the nearest grown lion is from a point.
func guard(p: Vector3) -> float:
	var d := INF
	for l in lions: if l.health > 0.0 and l.side == 0: d = minf(d, l.position.distance_to(p))
	return d
func give_up(wait: float) -> void: quarry = null; _rest = wait; _chase = 0.0
func _prowl(dt: float) -> void:
	if Lion.away: quarry = null; return
	_rest -= dt
	if quarry != null:
		if not is_instance_valid(quarry) or not is_instance_valid(quarry.mind) or quarry.health <= 0.0: give_up(240.0); return
		_chase += dt; var near := members.filter(func(m: Prey) -> bool: return m.state == Prey.GRAZE).size()
		if guard(quarry.position) < 9.0 or Savanna.in_den(quarry.position.x, quarry.position.z) or near < 2 or _chase > 75.0 or quarry.position.distance_to(Vector3(centre.x, quarry.position.y, centre.y)) > 190.0: give_up(60.0); return
		if members.any(func(m: Prey) -> bool: return m.alive() and m.position.distance_to(quarry.position) < 45.0): quarry.mind.threat = 3.0
	elif _rest <= 0.0 and Engine.get_physics_frames() % 30 == 0 and alive() >= 2:
		var bd := INF
		for l in _cubs():
			if Savanna.in_den(l.position.x, l.position.z) or guard(l.position) < 22.0 or l.mind.age > 2.6: continue
			# they smell and hear a moving cub from far off; one lying still in the grass is hard to find
			var d := l.position.distance_to(Vector3(centre.x, l.position.y, centre.y)); var sense := lerpf(150.0, 100.0, Savanna.daylight)
			if l.pose == 2: sense = lerpf(38.0, 14.0, world.cover(l.position.x, l.position.z))
			if d < sense and d < bd: bd = d; quarry = l
		if quarry: _chase = 0.0; after.emit(quarry)
func _make() -> Prey: return Hyena.new()
# ------------------------------------------------ mobbing a grown lion
## Hyenas really do this: a clan rings a lion who is on his own, whoops, and takes turns to bite him from behind. The more they are and the weaker he
## is, the bolder they get; with others of his family beside him they do not dare. A roar, a rush or a blow takes their courage away again.
static var life: Life
static var lull := 120.0          # seconds until any clan may try it again
const ALONE := 45.0               # so near the family has to be to keep them off
var mob: Lion                     # who they stand around
var nerve := 0.0                  # 0 they only watch .. 1 they all want a bite
var hurting := false              # they have begun to bite
signal mobbed(stage: int)         # 0 they ring him, 1 they bite, 2 he has driven them off, 3 they lose interest or lose him
var _mob_t := 0.0; var _next := 0.0; var _bites := 0; var _den_t := 0.0; var _deaf := 0.0; var _from := Vector2.ZERO; var _was := 1.0
static func mobbing(l: Lion) -> Clan:
	for h: Herd in l.get_tree().get_nodes_in_group("herds"): if h is Clan and h.mob == l: return h
	return null
## How many hyenas he is a match for now.
func worth(l: Lion) -> float:
	var hp := life.health if life and l == lion else l.health
	return (5.4 if l.male else 4.0) * lerpf(0.30, 1.0, smoothstep(0.05, 0.95, hp)) * lerpf(0.80, 1.0, l.stamina) * clampf(l.vigour + 0.1, 0.5, 1.05) * lerpf(0.86, 1.0, Savanna.daylight)
func courage() -> float: return members.filter(func(m: Prey) -> bool: return m.alive() and m.state == Prey.GRAZE).size() / maxf(worth(lion), 0.5)
## The nearest grown lion of his own family.
func friend(l: Lion) -> float:
	var d := INF; for o: Lion in get_tree().get_nodes_in_group("lions"): if o != l and o.side == 0 and not o.cub and o.health > 0.15 and o.visible: d = minf(d, o.position.distance_to(l.position))
	return d
func _may(l: Lion) -> bool:
	if Lion.away or life == null or life.over or life.leaping or l.held or l.cub or l.side != 0 or raid != null or quarry != null: return false
	if Savanna.in_den(l.position.x, l.position.z, 14.0) or l.hunt.state in [Hunt.LIFT, Hunt.CARRY] and nerve < 0.1 and mob == null: return false
	return life.prides == null or not life.prides.is_inside_tree() or life.prides.hostile() == null
func _look_him_over() -> void:
	var d := centre.distance_to(Vector2(lion.position.x, lion.position.z)); var weak := 1.0 - smoothstep(0.3, 0.8, life.health) if life else 0.0
	var sense := lerpf(75.0, 55.0, Savanna.daylight) + 80.0 * weak + (30.0 if lion.hunt.state == Hunt.EAT else 0.0)      # they smell blood
	if d > sense or alive() < 3 or not _may(lion): return
	var c := courage(); if c < 0.85 or friend(lion) < ALONE: return
	if randf() < clampf((c - 0.9) * 0.02, 0.001, 0.03) * lerpf(0.22, 0.5, weak): begin(lion)      # a healthy lion hardly ever has to go through this
func begin(l: Lion) -> void:
	mob = l; nerve = 0.0; hurting = false; _mob_t = 0.0; _next = 3.0; _bites = 0; _deaf = 0.0; _den_t = 0.0; food = null; _from = Vector2(l.position.x, l.position.z); _was = life.health if life else 1.0; lazy = 1
	var i := 0; for m: Hyena in members: if m.alive(): m.slot = i; i += 1; m.shy = 0.0; m.dash = false
	for m in members: if m.alive() and randf() < 0.6: m.say()
	mobbed.emit(0)
func end(stage: int) -> void:
	if mob == null: return
	mob = null; hurting = false; nerve = 0.0; give_up(120.0); lull = randf_range(420.0, 800.0); for m: Hyena in members: m.dash = false; if stage == 2 and m.alive() and m.state == Prey.GRAZE: m.bolt()
	anchor = centre + (centre - _from).normalized() * 70.0; _stay = 60.0; mobbed.emit(stage)
func _mob(dt: float) -> void:
	_mob_t += dt; _next -= dt; _deaf -= dt; var l := mob; var here := Vector2(l.position.x, l.position.z)
	if not is_instance_valid(l) or not _may(l) or alive() < 2: end(2 if alive() < 2 else 3); return
	if friend(l) < 17.0: end(2); return                        # help is here
	var c := courage(); var near := members.filter(func(m: Prey) -> bool: return m.alive() and m.p2().distance_to(here) < 30.0).size()
	_den_t = _den_t + dt if near == 0 and _mob_t > 12.0 else 0.0
	if _den_t > 6.0: end(3); return
	if here.distance_to(_from) > 230.0 or _mob_t > (45.0 if not hurting else 110.0) and nerve < 0.9: end(3 if not hurting else 2); return
	# standing over them, awake and strong, he can keep a small clan in doubt for ever; a tired one cannot
	nerve = clampf(nerve + dt * clampf((c - 0.95) * 0.10, -0.05, 0.12) * (1.0 if near >= 3 else 0.2), 0.0, 1.0)
	if hurting and nerve <= 0.05: end(2); return              # they have had enough of him
	if nerve > 0.42 and not hurting: hurting = true; mobbed.emit(1)
	if not hurting or _next > 0.0 or l._stagger > 0.3: return
	var f := Vector2(-sin(l.heading), -cos(l.heading)); var best: Hyena = null; var bs := -INF
	for m: Hyena in members:
		if not m.alive() or m.state != Prey.GRAZE or m.shy > 0.0 or m.dash: continue
		var v := m.p2() - here; var d := v.length(); if d > 12.0 or f.dot(v / maxf(d, 0.1)) > 0.25: continue
		var s := -f.dot(v / maxf(d, 0.1)) * 4.0 - d * 0.3 + randf(); if s > bs: bs = s; best = m
	if best: best.dash = true; best.run = 0.0; _next = lerpf(3.8, 1.8, nerve) * randf_range(0.8, 1.3)
	else: _next = 0.4
## One of them gets a bite in, and he feels it more when he is already down to little.
func bite(by: Hyena) -> void:
	_bites += 1; var v := mob.position - by.position; v.y = 0.0; mob.bitten(0.030 * randf_range(0.7, 1.25), v.normalized() * 1.1); nerve = minf(nerve + 0.03, 1.0)
## A paw through the air: those in front of him jump back.
func swept(here: Vector2, f: Vector2) -> bool:
	var n := 0; for m: Hyena in members: if m.alive() and m.p2().distance_to(here) < 5.5 and f.dot((m.p2() - here).normalized()) > 0.25: m.dash = false; m.shy = maxf(m.shy, randf_range(1.4, 2.4)); n += 1
	if n: cowed(0.10); _next = maxf(_next, 1.6)
	return n > 0
## He faces them, runs at them or hits one.
func cowed(by: float) -> void: nerve = maxf(nerve - by, 0.0)
func forget() -> void: super.forget(); mob = null; hurting = false; nerve = 0.0; quarry = null; for m in members: if m is Hyena: m.dash = false; m.shy = 0.0
static var _clock := -1; var _din: AudioStreamPlayer3D
## Their giggling and whooping all round him.
func _uproar(dt: float) -> void:
	if _din == null:
		if mob == null: return
		var s: AudioStreamWAV = load("res://audio/hyena_mob.wav"); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate); _din = AudioStreamPlayer3D.new(); _din.stream = s; _din.unit_size = 12.0; _din.max_distance = 170.0; _din.volume_db = -50.0; _din.bus = "Animals"; add_child(_din)
	var near := mob != null and centre.distance_to(Vector2(mob.position.x, mob.position.z)) < 30.0; _din.position = Vector3(centre.x, world.ground(centre.x, centre.y) + 0.8, centre.y); _din.volume_db = move_toward(_din.volume_db, lerpf(-9.0, 0.0, nerve) if near else -50.0, dt * (22.0 if near else 14.0))
	if near and not _din.playing: _din.play(randf() * 9.0)
	elif _din.volume_db <= -49.0 and _din.playing: _din.stop()
func _physics_process(dt: float) -> void:
	super._physics_process(dt); _uproar(dt)
	if _clock != Engine.get_physics_frames(): _clock = Engine.get_physics_frames(); lull -= dt
	if asleep: quarry = null; if mob: end(3)
	if asleep: return
	if mob: _mob(dt); return
	if raid: return
	if Engine.get_physics_frames() % 60 == get_index() % 60 and lull <= 0.0: _look_him_over(); if mob: return
	_prowl(dt)
	if food != null and (not is_instance_valid(food) or food.is_queued_for_deletion() or food.meat <= 0.0 or food.stored or food.p2().distance_to(centre) > 210.0): food = null
	if Engine.get_physics_frames() % 45 == 0 and food == null:
		bold = 0.0; told = false; var bd := 170.0
		for h: Herd in get_tree().get_nodes_in_group("herds"):
			if h == self or h.asleep: continue
			for m in h.members:
				var d := m.p2().distance_to(centre)
				if m.state == Prey.DEAD and not m.stored and m.meat > 0.05 and m.dead_for > 14.0 and d < bd: bd = d; food = m
	if food:
		if centre.distance_to(food.p2()) < 32.0:
			bold = minf(bold + dt / 55.0, 1.0)
			if not told: told = true; arrived.emit()
	if food == null and centre.distance_to(anchor) < 10.0: _move_on()
func _scatter(at: Vector3) -> void:
	var by: Lion = null; for l in lions: if l.position.distance_to(at) < 6.0: by = l
	for m: Hyena in members: if m.alive() and m.position.distance_to(at) < 55.0: raid.driven(m, by); if m.state == Prey.GRAZE: m.bolt()
func roar_heard(at: Vector3) -> void:
	if asleep: return
	if mob and mob.position.distance_to(at) < 12.0:             # his own voice: it works, but a clan that smells blood comes back
		if courage() < 1.35 or not hurting and nerve < 0.2 or _deaf > 0.0 and randf() < 0.35: end(2)
		else: cowed(0.45); _deaf = 25.0; _next = 5.0; for m: Hyena in members: m.dash = false; m.shy = maxf(m.shy, randf_range(2.5, 5.0))
		return
	if mob and mob.position.distance_to(at) < 110.0: end(2); return      # another lion roars close by
	if raid: _scatter(at); return
	if members.any(func(m: Prey) -> bool: return m.alive() and m.position.distance_to(at) < 60.0): bold = 0.0; give_up(60.0)
	for m in members: if m.state == Prey.GRAZE and m.position.distance_to(at) < 60.0: (m as Hyena).bolt()
