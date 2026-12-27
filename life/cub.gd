class_name Cub
extends Node
## A cub's mind: play and sleep in the den, later trail after the parents, hide during a hunt, and run to the meat.
const DEN_AGE := 0.35             # years spent in the den, on milk
var me: Lion
var boss: Lion
var life: Life
var dam := 1                      # whose cub: 0 you, 1 your companion, 2 the second lioness, -1 nobody left
var world: Savanna
var herds: Array[Herd] = []
var age := 0.0
var male := true
var called := ""
var slot := 0
var _called := 0.0                # seconds left of answering his call
var gone := false
const HUNT_AGE := 1.0             # clumsy at one year, able by two and a half
var _prey: Prey; var _hunt_t := 0.0; var _run_t := 0.0; var _rest := 0.0
func _exit_tree() -> void: _give_up(0.0)
func _give_up(rest: float) -> void:
	_prey = null; _rest = rest; if not is_instance_valid(me): return
	me.hunt.tame = true
	for h in herds: if is_instance_valid(h): h.lions.erase(me)
## Something to eat: help with what the others are holding, or go for small game when hungry.
func _quarry() -> Prey:
	var best: Prey = null; var bd := 45.0
	for h in herds:
		if h.asleep or h.kind == "hyena" or h is Giants or h.kind in ["buffalo", "giraffe"] and age < 2.0: continue
		for m in h.members: if m.state == Prey.HELD and m.holders.size() < 2 and m.position.distance_to(me.position) < bd: bd = m.position.distance_to(me.position); best = m
	if best or me.hunt.food > (0.25 if order == WITH_HIM else 0.45) or boss.lock != null or boss.rig.stalk > 0.5: return best
	if mum() and mum().mode in [Mate.FLANK, Mate.READY, Mate.CHASE] and _p(mum().me).distance_to(_p(me)) < 90.0: return null      # do not spoil hers
	bd = 150.0 if me.hunt.food > 0.1 else 320.0
	for h in herds:
		if h.asleep or not h.kind in ["impala", "warthog"]: continue
		for m in h.members: if m.alive() and m.state != Prey.CHARGE and m.position.distance_to(me.position) < bd: bd = m.position.distance_to(me.position); best = m
	return best
## Big cubs feed themselves when they must: creep up, a short rush, and hang on.
func _hunt(dt: float) -> bool:
	_rest -= dt
	if me.hunt.state == Hunt.HOLD: me.auto.eat = true; me.auto.attack = Engine.get_physics_frames() % 40 == slot; return true
	if me.hunt.state == Hunt.FINISH: return true
	if _prey == null:
		if age < HUNT_AGE or _rest > 0.0 or _called > 0.0 or me.hunt.state != Hunt.NONE or Engine.get_physics_frames() % 30 != slot or _meal != null and me.hunt.food < 0.95: return false
		_prey = _quarry(); if _prey == null: return false
		_hunt_t = 0.0; _run_t = 0.0
		for h in herds: if not h.lions.has(me): h.lions.append(me)
	if not is_instance_valid(_prey) or not _prey.alive() or _called > 0.0: _give_up(2.0); return false
	_hunt_t += dt; var v := _prey.p2() - _p(me); var d := v.length(); var held := _prey.state == Prey.HELD
	if held and _prey.holders.size() > 1 or _hunt_t > 160.0 or _run_t > 14.0 or d > 340.0: _give_up(35.0); return false
	me.auto.look = (_prey.position - me.position).normalized()
	if held or _run_t > 0.0 or d < 13.0 or _prey.state == Prey.FLEE and d < 24.0:
		_run_t += dt; me.hunt.tame = false; _go(_prey.p2() + _prey.fwd() * _prey.speed * clampf(d / 14.0, 0.0, 1.0), "run" if not held or d > 4.0 else "trot")
		if me.hunt.prompt.begins_with("E"): me.auto.attack = true
	elif d > 48.0: _go(_prey.p2(), "trot")
	else: _go(_prey.p2(), "stalk"); me.auto.stalk = true
	return true
enum {AUTO, WITH_HIM, WAIT}
var order := AUTO                 # what he told it: nothing, come along, or hide and wait
var threat := 0.0                 # seconds since hyenas were close, counting down
var killed := ""                  # who did it, if it was not hunger
var lions_near := false           # running from lions: the den is no safe place then
func mauled(harm: float) -> void:
	Scars.blow(me, "lion", 0.12, Vector3(0, 0, 1)); threat = 3.0; lions_near = true; me.health -= harm; me.growl("snarl", -6.0); me.speed *= 0.4
	if me.health <= 0.0: killed = "strange lions"; gone = true
var _cry := 0.0
const FIRST_WALK := 0.10          # too small to go anywhere before this
func told(o: int) -> bool:
	if o == WITH_HIM and age < FIRST_WALK: return false
	order = o; get_tree().create_timer(randf_range(0.2, 0.9), false).timeout.connect(func() -> void: me.answer(2.1))
	if me.hunt.state != Hunt.NONE and o == WITH_HIM: me.hunt.let_go(); me.hunt.state = Hunt.NONE
	_called = 25.0 if o == WITH_HIM else 0.0; return true
## A hyena's bite. Small cubs are nearly helpless; a big one strikes back and may drive it off.
func bitten(by: Hyena) -> void:
	var near := 0
	for l: Lion in get_tree().get_nodes_in_group("lions"): if l.cub and l != me and l.health > 0.0 and l.position.distance_to(me.position) < 5.0: near += 1
	var fight := clampf(smoothstep(0.7, 2.6, age) * 0.85 + near * 0.08, 0.0, 0.9); threat = 3.0
	if randf() < fight: me.auto.attack = true; me.growl("snarl", -3.0); _hit = 0.4; _enemy = by.position; by.bolt(); return
	Scars.blow(me, "hyena", 0.1, Vector3.ZERO); me.health -= lerpf(0.24, 0.06, smoothstep(0.3, 2.4, age)); me.growl("snarl", -6.0); me.speed *= 0.5
	if me.health <= 0.0: killed = "hyenas"; gone = true
var _wind := 6.0                 # seconds of running left in short legs
var _hit := 0.0; var _enemy := Vector3.ZERO
## Run for a grown lion, or the den if that is nearer. A big cub turns on them when caught.
func _flee(dt: float) -> void:
	threat -= dt; _cry -= dt; _hit -= dt; if _prey != null: _give_up(10.0)
	if me.hunt.state != Hunt.NONE: me.hunt.let_go(); me.hunt.state = Hunt.NONE
	if _cry <= 0.0: _cry = randf_range(1.6, 3.0); me.answer(2.3)
	if _hit > 0.0: me.pose = 0; me.auto.look = (_enemy - me.position).normalized(); me.auto.attack = _hit > 0.36; return
	var to := _p(boss); if mum() and _p(mum().me).distance_to(_p(me)) < to.distance_to(_p(me)): to = _p(mum().me)
	if not lions_near and Savanna.DEN.distance_to(_p(me)) < to.distance_to(_p(me)): var out := Savanna.DEN + Savanna.DEN_OUT * 6.0; to = Savanna.DEN if _p(me).distance_to(Savanna.DEN) < 8.0 or (_p(me) - Savanna.DEN).normalized().dot(Savanna.DEN_OUT) > 0.8 else out
	_wind -= dt; if to.distance_to(_p(me)) > 2.0: _go(to, "run" if _wind > 0.0 else "trot")
var _t := randf() * 6.0
var _goal := Vector2.ZERO
var _mood := 0                    # 0 sleep, 1 potter about, 2 chase
var _meal: Prey
var _stuck := 0.0; var _turn := 0.0; var _way := 1.0
func _ready() -> void:
	process_physics_priority = -4; me.tree_exiting.connect(func() -> void: _give_up(0.0))
	me.hunt.event.connect(func(t: String) -> void:
		if not t.ends_with(" down"): return
		var k := t.trim_suffix(" down").to_lower(); var what := ("an " if k == "impala" else "a ") + k; life.note.emit("%s has caught %s" % [called, what])
		if me.hunt.kills.size() == 1 and me.hunt.kills.values()[0] == 1: life.tell("%s makes a first kill, %s." % [called, what]))
func apply() -> void: me.male = male; me.set_size(Life.size_at(age, male) * lerpf(1.0, Life.frame(me.genes), smoothstep(0.8, 3.0, age))); me.vigour = lerpf(0.72, 1.0, clampf(age / 2.8, 0.0, 1.0)); me.sneak = lerpf(0.55, 0.9, clampf(age / 3.0, 0.0, 1.0)); me.hunt.power = lerpf(0.3, 0.6, clampf((age - 1.0) / 2.0, 0.0, 1.0)) * Genes.grip(me.genes); me.rig.set_age(age, male); me.voice = lerpf(1.9, 1.1, clampf(age / 2.5, 0.0, 1.0)); me.years = age
func grow(d: float) -> void:
	age += d / Life.DAYS_PER_YEAR
	_unfed = 0.0 if not boss.male and boss.position.distance_to(me.position) < 7.0 and boss.hunt.food > 0.02 else _unfed + d
	if age < DEN_AGE and milk(): me.hunt.food = 1.0; me.hunt.water = 1.0; gone = me.health <= 0.0; me.health = me.health if gone else minf(me.health + d / 2.0, 1.0); return      # on milk
	me.health = Life._live(me, d, me.health, 1.0 if age > 2.5 else 1.8 if age > 1.2 else 2.8); gone = me.health <= 0.0
## Milk: from the mother, or from any other who has cubs in the den. You must come home often enough.
var _unfed := 0.0
func milk() -> bool:
	if dam > 0 and life.here(dam): return true
	if _unfed < 1.0 and (dam == 0 or life.milks(0)): return true
	return life.here(1) and life.milks(1) or life.here(2) and life.milks(2)
## The grown one it keeps to when not with you.
func mum() -> Mate:
	if dam == 2 and life.here(2): return life.sister
	return life.mate if life.here(1) else life.sister if life.here(2) else null
func come() -> void:
	get_tree().create_timer(randf_range(0.0, 0.9), false).timeout.connect(func() -> void: me.answer(2.1))
	if order == WAIT: order = WITH_HIM
	if age >= DEN_AGE or order == WITH_HIM: _called = 25.0; me.hunt.let_go(); me.hunt.state = Hunt.NONE
func hungry() -> bool: return (age >= DEN_AGE or not milk()) and me.hunt.food < 0.2
func _p(n: Node3D) -> Vector2: return Vector2(n.position.x, n.position.z)
func _go(to: Vector2, gait: String, amount := 1.0) -> void:
	var here := _p(me); var w := (to - here).normalized(); w = (w + world.avoid(here, w, me.speed)).normalized(); var dt := get_physics_process_delta_time()
	_stuck = _stuck + dt if me.is_on_wall() and me.get_real_velocity().length() < 0.3 else maxf(_stuck - dt, 0.0); _turn -= dt
	if _stuck > 0.8: _stuck = 0.0; _turn = 1.6; _way = -_way
	if _turn > 0.0: w = w.rotated(_way * 1.6)
	me.pose = 0; me.auto.y = -amount; me.auto.yaw = atan2(-w.x, -w.y); me.jogging = gait == "trot"
	if gait == "run": me.auto.sprint = true
func _physics_process(dt: float) -> void:
	_t -= dt; me.auto = {x = 0.0, y = 0.0}; me.winded = false; me.stamina = maxf(me.stamina, 0.5)
	if me.health <= 0.0: me.pose = 2; return
	if age >= DEN_AGE and Engine.get_physics_frames() % 20 == slot: _meal = _find()
	if threat <= 0.0: _wind = minf(_wind + dt * 0.4, lerpf(5.0, 13.0, clampf(age / 2.6, 0.0, 1.0)))
	if threat <= 0.0: lions_near = false
	if threat > 0.0 and (lions_near or not Savanna.in_den(me.position.x, me.position.z, 4.0)): _flee(dt)
	elif order == WAIT and me.hunt.food > 0.12: threat = 0.0; me.auto.stalk = true; me.pose = 2      # flat in the grass
	elif _hunt(dt): pass
	elif order != WITH_HIM and (age < DEN_AGE or (_meal == null or me.hunt.food > 0.9) and _p(me).distance_to(Savanna.DEN) < 9.0 and _p(boss).distance_to(_p(me)) > 45.0 and (mum() == null or _p(mum().me).distance_to(_p(me)) > 45.0)): _den()      # nobody near: stay in
	else: _trail()
	if not me.auto.has("look"): me.auto.look = -me.global_basis.z
func _den() -> void:
	var d := Savanna.DEN - Savanna.DEN_OUT * 0.6
	if _p(me).distance_to(d) > 4.5: _go(d if _p(me).distance_to(d) < 9.0 else Savanna.DEN + Savanna.DEN_OUT * 6.0, "trot"); return
	if _t <= 0.0:
		_mood = [0, 0, 1, 1, 2].pick_random() if Savanna.daylight > 0.3 else 0; _t = randf_range(4.0, 9.0) * (2.0 if _mood == 0 else 1.0); _goal = d + Vector2.from_angle(randf() * TAU) * randf_range(0.5, 2.4)
	match _mood:
		0: me.pose = 2
		1: if _p(me).distance_to(_goal) > 0.4: _go(_goal, "walk", 0.7)
		2:
			var o := _sibling(); if o: _go(_p(o), "trot") if _p(o).distance_to(_p(me)) > 0.7 else _swat(o)
	if mum() and _mood != 2: me.auto.look = (mum().me.position - me.position + Vector3.UP * 0.6).normalized()
func _swat(o: Lion) -> void:
	me.auto.look = (o.position - me.position).normalized(); if randf() < 0.02: me.auto.attack = true
func _sibling() -> Lion:
	var best: Lion = null; var bd := 9.0
	for l: Lion in get_tree().get_nodes_in_group("lions"): if l != me and l.cub and l.position.distance_to(me.position) < bd: bd = l.position.distance_to(me.position); best = l
	return best
func _trail() -> void:
	var to: Lion = boss; if _called <= 0.0 and order != WITH_HIM and mum() and mum().mode != Mate.NURSE and boss.position.distance_to(me.position) > mum().me.position.distance_to(me.position): to = mum().me
	var gap := _p(to).distance_to(_p(me)); var far := _p(boss).distance_to(_p(me))
	if _called > 0.0:                                          # he called: straight to him
		_called = _called - get_physics_process_delta_time() if far > 3.0 else 0.0
		if far > 3.0: _go(_p(boss), "run" if far > 7.0 else "trot"); return
	if boss.hunt.state != Hunt.CARRY and Life.drink(me, 30.0, func(v: Vector2, gait: String) -> void: _go(_p(me) + v, gait)): return
	# meat first
	if age < DEN_AGE and Engine.get_physics_frames() % 20 == slot: _meal = _find()
	if _meal and is_instance_valid(_meal) and me.hunt.food < 0.95 and _meal.carrier == null:
		if me.hunt.state == Hunt.EAT: me.auto.eat = true; return
		var q := _meal.nearest(me.global_position); var v := Vector2(q.x, q.z) - _p(me)
		if v.length() < 0.55 + 0.75 * me.size + _meal.rig.half_width: me.auto.eat = true; me.auto.look = (q - me.position).normalized()
		else: _go(Vector2(q.x, q.z), "trot" if v.length() > 4.0 else "walk")
		return
	# the parents are hunting: lie flat and wait
	var hunt := boss.rig.stalk > 0.5 or boss.hunt.state == Hunt.HOLD or boss.lock != null and boss.lock.alive() or mum() != null and mum().mode in [Mate.FLANK, Mate.READY, Mate.CHASE] and _p(mum().me).distance_to(_p(me)) < 90.0
	if hunt and far < 110.0: me.pose = 2 if boss.lock or boss.hunt.state == Hunt.HOLD else 0; me.auto.stalk = true; me.auto.look = (boss.position - me.position).normalized(); return
	if far > 170.0:                                            # left behind: catch up out of sight
		var b := _p(boss) + Vector2.from_angle(randf() * TAU) * 45.0; var cam := boss.cam
		if cam and not cam.is_position_in_frustum(Vector3(b.x, world.ground(b.x, b.y) + 0.5, b.y)) and world.is_free(b, 1.0) and Savanna.inside(b, 20.0): me.global_position = Vector3(b.x, world.ground(b.x, b.y) + 0.1, b.y); me.rig.reset_pose()
	var spot := _p(to) - Vector2(-sin(to.heading), -cos(to.heading)).rotated((slot % 5 - 1) * 0.5) * (2.4 + 0.5 * slot); var d := spot.distance_to(_p(me))
	if gap > 9.0 or d > 7.0: _go(spot, "run" if gap > 14.0 or to.speed > 3.0 else "trot")
	elif to.speed > 0.3 and d > 0.6: _go(spot, "trot" if d > 2.0 or to.speed > 1.2 else "walk")
	elif to.pose == 2 or _t < -20.0: me.pose = 2 if to.pose == 2 or fmod(-_t, 60.0) > 30.0 else 1
	if to.speed > 0.3: _t = 0.0
func _find() -> Prey:
	var best: Prey = null; var bd := 32.0 if me.hunt.food > 0.5 or age < DEN_AGE else 120.0 if order == WITH_HIM else 300.0      # a hungry one walks a long way to meat
	for h in herds:
		if h.asleep: continue
		for m in h.members: if m.state == Prey.DEAD and m.meat > 0.0 and m.carrier == null and m.position.distance_to(me.position) < bd: bd = m.position.distance_to(me.position); best = m
	return best
