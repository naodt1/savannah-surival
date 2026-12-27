class_name Mate
extends Node
## The lioness's mind. She has the same body as the player (class Lion) and is steered through its scripted input.
## Follow, wait, or hunt together: circle the herd out of sight, crouch, and charge when you do.
enum {FOLLOW, STAY, FLANK, READY, CHASE, FEAST, NURSE}
## A lioness hunts, waits for the male at the meat, and nurses. A male keeps the border, comes to a fight or a buffalo, and eats first.
var other: Mate             # the second companion, if there is one
var quiet := false          # the other one does the talking
var own := false            # hunting or eating on its own account, not at your call
var _tired := 0.0           # seconds before it tries another hunt alone
func _tell(t: String) -> void: if not quiet: note.emit(t)
var court := false          # with him, and nothing else
var _home_t := 0.0
var duty := false           # has cubs in the den: hunts when she must, then goes back to them
func _say(m: String, f: String) -> String: return m if me.male else f
var gone := false          # dead, until another takes her place
func die() -> void: gone = true; duty = false; court = false; me.hunt.let_go(); me.hunt.state = Hunt.NONE; mode = FOLLOW; goal = null; target = null; me.greet = Vector3.ZERO
## Not part of the story just now: no body, nobody sees or smells her.
func away() -> void: die(); me.visible = false; me.health = 0.0; me.remove_from_group("lions"); me.global_position = Vector3(0, -200, 6000); me.process_mode = Node.PROCESS_MODE_DISABLED
func back() -> void: me.process_mode = Node.PROCESS_MODE_INHERIT; me.add_to_group("lions")
func revive(at: Vector3) -> void:
	gone = false; back(); me.visible = true; me.health = 1.0; me.pose = 0; me.rig.lie = 0.0; me.hunt.food = 1.0; me.hunt.water = 1.0; me.global_position = at; me.velocity = Vector3.ZERO; me.stamina = 1.0; _seen = null; leave_den(); me.rig.reset_pose()
## He called: drop everything and come.
func come() -> void:
	me.answer(1.15)
	if mode == NURSE: note.emit("%s stays with the little ones" % me.get_meta("called", "She")); return
	if me.hunt.state == Hunt.HOLD or me.hunt.state == Hunt.FINISH: return
	me.hunt.let_go(); me.hunt.state = Hunt.NONE; goal = null; target = null; _seen = boss.lock; own = false; _enter(FOLLOW); _called = 75.0 if me.male else 25.0
var _called := 0.0
func _steer(v: Vector2, gait: String) -> void: _go(v, gait)
## Meat lies in the den while she nurses: she eats there.
func _den_meal() -> bool:
	if me.hunt.state == Hunt.EAT: me.pose = 0; me.auto.eat = me.hunt.food < 0.97; return true
	if me.hunt.food > 0.7: return false
	var c := _carcass(); if c == null or c.p2().distance_to(Savanna.DEN) > 9.0: return false
	var q := c.nearest(me.global_position); var v := Vector2(q.x, q.z) - _p(me); me.pose = 0
	if v.length() < 1.75: me.auto.eat = true; me.auto.look = (q - me.position).normalized()
	else: me.jogging = false; me.auto.y = -0.8; me.auto.yaw = atan2(-v.x, -v.y)
	return true
func to_den() -> void: me.remove_meta("thirsty") if me.has_meta("thirsty") else null; me.hunt.let_go(); own = false; duty = true; _enter(NURSE); _home_t = 0.0
func leave_den() -> void: duty = false; _enter(FOLLOW)
func at_den() -> bool: return _p(me).distance_to(Savanna.DEN) < 3.2
func t_home() -> float: return _home_t
var second := false          # lies beside the first one in the den
## A nursing mother slips out to hunt, as they do, but not close to birth, and two mothers take turns.
func _may_go() -> bool:
	if prides == null or prides.life == null: return false
	var left: float = prides.life.due(prides.life.who(self)); if left >= 0.0 and left < 0.3: return false
	return me.hunt.food < 0.1 or other == null or other.gone or not other.duty or other.mode == NURSE
func _nurse(dt: float) -> void:
	if me.hunt.water < 0.4 or me.has_meta("thirsty"): if Life.drink(me, 900.0, _steer): return
	if _den_meal(): return
	if me.hunt.food < 0.4 and _may_go() and _hungry_hunt(): return
	_home_t += dt; var nest := Savanna.DEN + Vector2(-Savanna.DEN_OUT.y, Savanna.DEN_OUT.x) * (1.7 if second else -0.3); var d := _p(me).distance_to(nest); var front := Savanna.DEN + Savanna.DEN_OUT * 9.0; var v := _p(me) - nest
	if d < 1.2: me.pose = 2; return
	me.pose = 0; var straight := d < 10.5 and v.normalized().dot(Savanna.DEN_OUT) > 0.6 or d < 3.0
	if straight: me.auto.y = -1.0; me.auto.yaw = atan2(v.x, v.y); me.jogging = false
	else: _go(front - _p(me), "run" if d > 60.0 and not me.winded else "trot")

var me: Lion
var boss: Lion
var world: Savanna
var herds: Array[Herd] = []
var mode := FOLLOW
var target: Herd
var goal: Prey
var _shown: Prey           # her last kill, already pointed out to you
var _stuck := 0.0; var _detour := 0.0; var _way := 1.0; var _last := Vector2.ZERO
var _seen: Prey            # the lock she has already acted on
var _angle := 0.0
var _turn := 1.0
var _t := 0.0
var _idle := 0.0
var _tick := 0
var _side := 1.0
var _look := Vector3.FORWARD
var _voice: AudioStreamPlayer3D
signal note(text: String)

func _ready() -> void:
	process_physics_priority = -5
	_voice = AudioStreamPlayer3D.new(); _voice.stream = load("res://audio/call.wav"); _voice.unit_size = 10.0; boss.add_child(_voice); _voice.position.y = 1.0
	me.hunt.event.connect(func(t: String) -> void:
		if t != "Full": _tell(_say("He: ", "She: ") + t.to_lower()))
func status() -> String:
	if me.hunt.state == Hunt.HOLD: return "has one, help!" if boss.hunt.state != Hunt.HOLD else "pulling it down with you"
	if me._stagger > 0.0: return "knocked back"
	if me.male and mode == FOLLOW and _called <= 0.0: return _doing
	if own and mode != FEAST: return "hunting"
	if mode == FEAST and _guard > 0.0 and me.hunt.state == Hunt.NONE: return "keeping meat for the cubs"
	match mode:
		STAY: return "waiting here"
		FLANK: return "circling round"
		READY: return "in position"
		CHASE: return "chasing"
		NURSE: return "in the den"
		FEAST: return "eating" if me.hunt.state == Hunt.EAT else "going to the kill"
	return "with you"
func _p(l: Node3D) -> Vector2: return Vector2(l.position.x, l.position.z)
func _enter(m: int) -> void: mode = NURSE if m == FOLLOW and duty else m; _t = 0.0; _idle = 0.0

# ---------------------------------------------------------------- what you ask of her
func ask() -> void:
	own = false
	if me.male and _p(boss).distance_to(_p(me)) > 160.0:                 # out on the border: he hunts with her when he is near enough to be asked
		if other == null or other.gone: _tell("He is too far away. Tell him to follow first (Q)")
		return
	if me.male: _called = 75.0
	if not quiet: _voice.play()
	if duty or mode == NURSE: _tell("She will not leave the den now"); return
	if me.hunt.state == Hunt.HOLD or mode == CHASE: return
	if boss.hunt.state == Hunt.HOLD: goal = boss.hunt.prey; target = goal.herd; _enter(CHASE); return
	if mode == FLANK or mode == READY: _tell("Go!"); goal = null; _enter(CHASE); return
	if boss.lock and boss.lock.alive():
		target = boss.lock.herd
		if target is Giants: target = null; _tell(_say("He will not go near %s", "She will not go near %s") % Prey.PLURAL[boss.lock.kind]); return      # no lion in its right mind
	else: _pick_herd()
	if target == null: _tell("No prey nearby"); return
	if _running(): goal = null; _enter(CHASE); _tell(_say("He goes after them", "She goes after them")); return
	_plan()
const LEAVE := ["hyena", "elephant", "rhino", "leopard", "cheetah", "cattle"]      # not worth it, or far too dangerous
func _pick_herd() -> void:
	var aim := boss.cam.aim() if boss.cam else -boss.global_basis.z; var a := Vector2(aim.x, aim.z).normalized(); target = null; var best := INF
	for h in herds:
		if h.alive() == 0 or h.asleep or h.kind in Mate.LEAVE: continue
		var v := h.centre - _p(boss); var s := v.length() * (1.7 - a.dot(v.normalized()))
		if v.length() < 170.0 and s < best: best = s; target = h
func _plan() -> void:
	# choose the side she is already on, unless that leads into water or off the plain
	var from := (_p(boss) - target.centre).angle(); var mine := angle_difference(from, (_p(me) - target.centre).angle()); _turn = 1.0 if mine >= 0.0 else -1.0
	for k in 2:
		_angle = from + _turn * 1.45; var spot := target.centre + Vector2.from_angle(_angle) * 34.0
		if k == 0 and other and other.target == target and other.mode in [FLANK, READY] and other._turn == _turn: _turn = -_turn; continue      # one on each wing
		if Savanna.pool_dist(spot) > 20.0 and Savanna.inside(spot, 60.0): break
		_turn = -_turn
	_tell(_say("He circles round the %s", "She circles round the %s") % Prey.PLURAL[target.kind]); _enter(FLANK)
func stay() -> void:
	if me.male and _called <= 0.0: return      # not with you just now
	if not quiet: _voice.play()
	if me.hunt.state == Hunt.HOLD or duty or mode == NURSE: return
	_enter(STAY if mode == FOLLOW else FOLLOW); _tell(_say("He waits here", "She waits here") if mode == STAY else _say("He comes back to you", "She comes back to you"))

## Told to wait where they are. False if they cannot.
func hold() -> bool:
	if gone or duty or mode == NURSE or me.hunt.state in [Hunt.HOLD, Hunt.FINISH] or me.male and _p(boss).distance_to(_p(me)) > 90.0: return false
	me.hunt.let_go(); me.hunt.state = Hunt.NONE; goal = null; target = null; own = false; _seen = boss.lock; _called = 0.0; _enter(STAY); me.answer(1.15); return true
## Sent at hyenas.
var _sic := 0.0
func sic(p: Prey) -> void: if not gone and not duty and mode != NURSE: _foe = p; _sic = 14.0; _called = 40.0
## Whatever you lock, she hunts; let go and she comes back. Told to stay, she waits for Q.
func _watch_lock() -> void:
	if _seen != null and not is_instance_valid(_seen): _seen = null
	var k := me.hunt.prey
	if k != null and is_instance_valid(k) and k.down() and k != _shown:            # she brought down another one: point you to the food
		_shown = k; if own: note.emit(("%s has killed %s. Come and eat" % [me.get_meta("called", "She"), "a " + k.herd.kind]).replace(" a impala", " an impala").replace(" a elephant", " an elephant"))
		if boss.hunt.state == Hunt.NONE and boss.lock and boss.lock.alive() and boss.lock.position.distance_to(boss.position) > 12.0: boss.lock = k; _seen = k
	if boss.lock == _seen: return
	if me.male and boss.lock and boss.lock.herd.kind != "buffalo": _seen = boss.lock; return
	var had := _seen; _seen = boss.lock
	if me.hunt.state != Hunt.NONE or mode == STAY or duty or mode == NURSE: return
	if _seen and _seen.alive():
		goal = null
		if target == _seen.herd and (mode == FLANK or mode == READY or mode == CHASE): return      # same herd: only the quarry changes
		_enter(FOLLOW); ask()
	elif had and had.alive() and _seen == null and (mode == FLANK or mode == READY): _enter(FOLLOW); _tell(_say("He comes back to you", "She comes back to you"))
func _running() -> bool: return target != null and target.members.any(func(m: Prey) -> bool: return m.state == Prey.FLEE)
func _sprung() -> bool: return _running() or own and mode == READY and _t > 4.0 and (other == null or other.mode != FLANK or _t > 25.0) or boss.hunt.state == Hunt.HOLD or boss.speed > 7.0 and _p(boss).distance_to(target.centre) < 50.0
func _nearest_gap() -> float:
	var g := INF
	for m in target.members: if m.alive(): g = minf(g, m.p2().distance_to(_p(me)))
	return g
func _carcass() -> Prey:
	var best: Prey = null; var bd := 260.0 if own else 45.0
	for h in herds:
		for m in h.members: if m.down() and m.meat > 0.0 and m.carrier == null and m.position.distance_to(me.position) < bd: bd = m.position.distance_to(me.position); best = m
	return best

# ---------------------------------------------------------------- moving
func _go(dir: Vector2, gait: String, amount := 1.0) -> void:
	var w := dir.normalized(); w = (w + world.avoid(_p(me), w, me.speed)).normalized()
	# pressed against a boulder or trunk: go round it, trying the other side next time
	var dt := get_physics_process_delta_time(); var here := _p(me); var moved := here.distance_to(_last) / dt; _last = here
	_detour -= dt; _stuck = _stuck + dt if moved < 0.45 and amount > 0.5 else 0.0
	if _stuck > 1.3 and _detour <= 0.0: _stuck = 0.0; _detour = 2.6; _way = -_way
	if _detour > 0.0: w = dir.normalized().rotated(_way * (2.0 if _detour > 1.7 else 1.2))
	me.auto.y = -amount; me.auto.yaw = atan2(-w.x, -w.y); me.jogging = gait == "trot"
	if gait == "run": me.auto.sprint = true
	elif gait == "stalk": me.auto.stalk = true
func _physics_process(dt: float) -> void:
	if gone: me.auto = {x = 0.0, y = 0.0}; me.pose = 2; return
	_watch_lock(); _tired -= dt; if own and (mode == FOLLOW or mode == NURSE): own = false
	if boss.hunt.share < 1.0 and me.male and me.hunt.state != Hunt.EAT: boss.hunt.share = 1.0
	_t += dt; _tick += 1; me.auto = {x = 0.0, y = 0.0}; var fwd := -me.global_basis.z; _look = fwd
	if court:
		var v := _p(boss) - _p(me); _look = boss.position - me.position + Vector3.UP * 0.1; me.pose = 0; mode = FOLLOW
		if v.length() > 1.75: _go(v, "walk", 0.8)
		else: me.greet = Vector3(v.x, 0, v.y).normalized(); me.auto.look = _look.normalized()
		return
	me.greet = Vector3.ZERO
	if boss.rig.is_roaring() and not me.rig.is_roaring() and prides and (prides.hostile() or prides.bearing_t > 0.0) and me.position.distance_to(boss.position) < 60.0 and me.speed < 0.4 and _tick % 50 == 0: me.auto.roar = true      # they roar together
	if me.hunt.state == Hunt.HOLD:
		if _tick % 48 == 0: me.auto.attack = true
		mode = CHASE
	elif me.hunt.state == Hunt.FINISH: mode = FEAST; _t = 0.0
	elif me._stagger <= 0.0 and _defend(): pass
	elif me._stagger <= 0.0:
		match mode:
			FOLLOW: _with_or_away(dt)
			STAY:
				if me.hunt.food < 0.2 and not me.male and _hungry_hunt(): return
				if me.male and me.hunt.food < 0.25: _enter(FOLLOW); return
				me.pose = 2 if _t > 1.5 else 0; _look = boss.position - me.position
			FLANK: _flank()
			READY:
				me.auto.stalk = true; me.pose = 0; var c := target.centre - _p(me); _look = Vector3(c.x, 0, c.y)
				if _sprung(): goal = null; _enter(CHASE)
				elif _nearest_gap() > 27.0: _enter(FLANK)                    # they drifted off: close up again
				elif absf(angle_difference(me.heading, atan2(-c.x, -c.y))) > 0.5: _go(c, "stalk", 0.25)
			CHASE: _chase()
			NURSE: _nurse(dt)
			FEAST: _feast()
	if boss.hunt.state == Hunt.CARRY and mode == FEAST: _enter(FOLLOW)
	if (boss.hunt.state == Hunt.FINISH or boss.hunt.state == Hunt.EAT) and mode != STAY and mode != NURSE and mode != FEAST and me.hunt.state == Hunt.NONE and _p(boss).distance_to(_p(me)) < 44.0: _enter(FEAST)
	me.auto.look = _look.normalized() if _look.length() > 0.1 else fwd

## A cub in trouble: she leaves everything and goes for the hyenas.
var _foe: Prey
var prides: Prides
## Beside him in a fight with other lions, until she is badly hurt.
func _stand_with_him() -> bool:
	if prides == null: return false
	var h := prides.hostile(); if h == null: return false
	if me.male and h.mood != Pride.FIGHT and boss.position.distance_to(me.position) > 25.0:          # he comes at once and stands in front
		if me.hunt.state != Hunt.NONE: me.hunt.let_go()
		me.pose = 0; _go(_p(boss) - _p(me), "run" if not me.winded else "trot"); return true
	var r := prides.rival_near(me.position, (240.0 if me.male else 45.0) if h.mood == Pride.FIGHT else 16.0); if r == null: return false
	if h.mood != Pride.FIGHT and boss.position.distance_to(me.position) < 40.0: return false
	if h.mood == Pride.FIGHT and r.speed > 3.0 and r.position.distance_to(boss.position) > 45.0:      # that one only backs away: back to where the fight is
		var other: Lion = null; for b in h.bodies: if b.me != r and b.me.health > 0.0 and b.me.position.distance_to(boss.position) < 65.0 and (other == null or b.me.male and not other.male): other = b.me
		if other == null: return false
		r = other
	if me.hunt.state != Hunt.NONE: me.hunt.let_go()
	var v := _p(r) - _p(me); me.pose = 0; _look = r.position - me.position
	if me.health < 0.4:
		if v.length() < 22.0: _go(-v, "run" if v.length() < 12.0 else "trot")
	elif v.length() > 1.8: _go(v, "run" if v.length() > 7.0 else "trot")
	else:
		_go(v, "walk", 0.12); if _t > 0.0 and _tick % 85 == 0: me.auto.attack = true
	return true
func _defend() -> bool:
	if _stand_with_him(): return true
	_sic -= get_physics_process_delta_time(); if _sic > 0.0 and is_instance_valid(_foe) and _foe.alive() and _foe.state != Prey.FLEE: return _at_foe()
	if _tick % 10 == 0 or _foe != null and (not is_instance_valid(_foe) or not _foe.alive()):
		_foe = null; var bd := 40.0 if mode == NURSE else 110.0
		for l: Lion in get_tree().get_nodes_in_group("lions"):
			if not l.cub or not is_instance_valid(l.mind) or l.mind.threat <= 0.0 or l.position.distance_to(me.position) > bd: continue
			for h in herds:
				if h.kind != "hyena" or h.asleep: continue
				for m in h.members: if m.alive() and m.state != Prey.FLEE and m.position.distance_to(l.position) < 45.0 and (_foe == null or m.position.distance_to(l.position) < _foe.position.distance_to(l.position)): _foe = m
	if _tick % 10 == 0 and _foe == null and _p(boss).distance_to(_p(me)) < (90.0 if _called <= 0.0 else 400.0) and mode != NURSE:      # hyenas all round him
		var c := Clan.mobbing(boss); if c: for m in c.members: if m.alive() and m.state != Prey.FLEE and (_foe == null or m.position.distance_to(boss.position) < _foe.position.distance_to(boss.position)): _foe = m
	return _foe != null and _at_foe()
func _at_foe() -> bool:
	if me.hunt.state != Hunt.NONE: me.hunt.let_go(); me.hunt.state = Hunt.NONE
	var v := _foe.p2() - _p(me); me.pose = 0; _go(v, "run"); _look = _foe.position - me.position; if v.length() < 3.5 and _tick % 30 == 0: me.auto.attack = true
	return true
var _doing := "resting"; var _beat := -1; var _stand := 0.0; var _call_t := 20.0
## For some hours every other day she could conceive, and then the male does not leave her side.
func _consort() -> bool: return prides != null and fmod(prides.day.days, 2.0) < 0.35 and prides.life.why_not() == "" and _p(boss).distance_to(_p(me)) < 130.0
func _with_or_away(dt: float) -> void:
	if me.male and _called <= 0.0 and prides != null and prides.is_inside_tree():
		if _consort(): _doing = "staying close to you"; _follow(dt)
		else: _patrol(dt)
		return
	if not me.male and _hungry_hunt(): return
	_follow(dt)
## Her own hunger, or that of the young who can eat meat but not yet feed themselves.
func _need() -> float:
	var f := me.hunt.food; if me.male or duty or prides == null or prides.life == null: return f
	for c: Cub in prides.life.cubs: if c.age >= Cub.DEN_AGE and c.me.health > 0.0: f = minf(f, c.me.hunt.food + 0.1)
	return f
## Lionesses do not wait to be asked when the family is hungry. The hungrier they are, the less they mind what you are doing.
func _hungry_hunt() -> bool:
	_guard = 0.0
	if _tick % 30 != 0 or _called > 0.0 or prides != null and prides.hostile() != null: return false
	var need := _need(); if need > 0.5: return false
	if boss.lock != null and boss.lock.alive() or boss.speed > 0.6 and need > 0.4: return false
	if boss.hunt.state != Hunt.NONE and (need > 0.25 or boss.hunt.state in [Hunt.HOLD, Hunt.FINISH]): return false
	own = true; var c := _carcass(); own = false
	if c != null:                                    # meat first, if there is any
		if c.state != Prey.DEAD or me.hunt.food > (0.45 if _awaited(c) else 0.8): return false
		own = true; _enter(FEAST); return true
	if _tired > 0.0 or me.stamina < 0.7: return false
	return _alone()
func _alone() -> bool:
	target = other.target if other and other.own and other.mode in [FLANK, READY] else null
	if target == null:
		var bd := 190.0 if _need() > 0.25 else 480.0      # the hungrier, the farther
		for h in herds:
			if h.alive() == 0 or h.kind in LEAVE or h.kind == "giraffe" or h.kind == "buffalo" and not me.male: continue
			var d := h.centre.distance_to(_p(me)); if d < bd: bd = d; target = h
	_tired = 70.0 if _need() > 0.25 else 25.0; if target == null: return false
	own = true; var q := quiet; quiet = true; _plan(); quiet = q
	if not me.male and not (other and other.own and other.target == target): note.emit("%s goes to hunt %s" % [me.get_meta("called", "She"), Prey.PLURAL[target.kind]])
	return true
## The male's round: rest by day, walk the border at dusk and night, mark it, roar, and go to meet strangers.
func _patrol(dt: float) -> void:
	_call_t -= dt; me.pose = 0; var here := _p(me)
	if Life.drink(me, 200.0, _steer): _doing = "drinking"; return
	if me.hunt.food < 0.6 and _tick % 30 == 0:
		own = true; if _carcass() != null: _enter(FEAST); return
		own = false; if me.hunt.food < 0.3 and _tired <= 0.0 and _alone(): return
	for p in prides.list:
		if not p.nomads or p.mood == Pride.LEAVE or p.at.distance_to(Prides.HOME) > Prides.REACH + 70.0: continue
		var to := p.at + (Prides.GATE - p.at).limit_length(30.0) - here; _doing = "facing strange males"; _look = Vector3(p.at.x - here.x, 0, p.at.y - here.y)
		if to.length() > 6.0: _go(to, "trot")
		elif _call_t <= 0.0 and me.speed < 0.4: _call_t = randf_range(9.0, 15.0); me.auto.roar = true
		return
	if Savanna.daylight > 0.6:
		var bed := Savanna.DEN + Savanna.DEN_OUT * 15.0 + Vector2(-Savanna.DEN_OUT.y, Savanna.DEN_OUT.x) * 6.0; _beat = -1
		if here.distance_to(bed) > 5.0: _doing = "going home to rest"; _go(bed - here, "trot" if here.distance_to(bed) > 60.0 else "walk")
		else: _doing = "resting"; me.pose = 2
		return
	_doing = "walking the border"
	if _beat < 0: _beat = prides.weakest()
	var post := prides.post(_beat)
	if here.distance_to(post) > 5.0: _stand = 0.0; _go(post - here, "trot" if here.distance_to(post) > 90.0 else "walk"); return
	if _stand == 0.0 and me.speed < 0.5: me.rig.mark = 1.0; prides.marks[_beat] = 1.0
	if me.speed < 0.5: _stand += dt
	if _stand > 2.5 and _call_t <= 0.0: _call_t = 60.0; me.auto.roar = true
	if _stand > 9.0: _stand = 0.0; _beat = (_beat + 1) % 8
func _follow(dt: float) -> void:
	_called -= dt; var busy := boss.hunt.state != Hunt.NONE and boss.hunt.state != Hunt.DRINK or boss.rig.stalk > 0.5
	if _called <= 0.0 and not busy:
		if Life.drink(me, 45.0, _steer): return
		if me.hunt.food < 0.6 and _tick % 30 == 0: var c := _carcass(); if c and c.state == Prey.DEAD and c.position.distance_to(boss.position) < 28.0: _enter(FEAST); return
	var b := Basis(Vector3.UP, boss.heading); var v := _p(me) - _p(boss); var lat := v.dot(Vector2(b.x.x, b.x.z))
	if other and quiet and other.mode == FOLLOW and not other.gone: _side = -other._side
	elif absf(lat) > 1.0: _side = signf(lat)
	if boss.hunt.state == Hunt.CARRY: _side = -boss.hunt._side      # the kill hangs on the other side
	var off := b * Vector3(_side * 2.3, 0, 1.1 if quiet else -0.1); var to := _p(boss) + Vector2(off.x, off.z) - _p(me); var d := to.length()
	if boss.speed < 0.3 and v.length() < 5.5 and (d < 1.3 or _idle > 0.0):
		_idle += dt; me.pose = boss.pose if boss.pose > 0 else 1 if _idle > 14.0 and boss.rig.stalk < 0.1 else 0
		if boss.rig.stalk > 0.5: me.auto.stalk = true; me.pose = 0      # stay low when he does
		_look = boss.position - me.position if fmod(_t, 9.0) < 3.0 else -boss.global_basis.z
		return
	_idle = 0.0; me.pose = 0
	if boss.rig.stalk > 0.5 and d < 12.0: _go(to, "stalk" if d < 5.0 else "walk"); return
	var need := boss.speed + (d - 0.8) * 0.7
	if need > 5.5 and d > 2.0 and not me.winded: _go(to, "run"); me.auto.easy = not boss.flat_out and d < 40.0
	elif need > 2.2: _go(to, "trot", clampf(need / Lion.TROT, 0.55, 1.0))
	elif d > 0.5: _go(to, "walk", clampf(need / Lion.WALK, 0.35, 1.0))

func _flank() -> void:
	if _sprung(): goal = null; _enter(CHASE); return
	var k: float = Prey.KIND[target.kind].flight; var v := _p(me) - target.centre; var gap := _nearest_gap(); var err := angle_difference(v.angle(), _angle); var out := v.normalized(); var tang := Vector2(-out.y, out.x) * signf(err)
	# never closer than the herd can notice at this pace
	var gait := "trot" if gap > 45.0 * k else "walk" if gap > 34.0 * k else "stalk"
	if absf(err) > 0.35: _go(tang + out * clampf((47.0 * k - gap) * 0.12, -0.8, 1.2), gait)
	else: _go(-out, gait)
	_look = Vector3(-v.x, 0, -v.y)
	if absf(err) <= 0.6 and gap < 17.5 * k + 1.0 or _t > (260.0 if own else 150.0): _enter(READY); _tell(_say("He is in position", "She is in position"))

func _chase() -> void:
	if boss.hunt.state == Hunt.HOLD and boss.position.distance_to(me.position) < 90.0: goal = boss.hunt.prey
	elif boss.lock and boss.lock.alive() and boss.lock.herd == target and boss.lock.state != Prey.CHARGE: goal = boss.lock
	elif goal and goal.down(): _enter(FEAST); return
	elif _tick % 12 == 0 or goal == null or not is_instance_valid(goal):
		var bd := INF; var old := goal; goal = null
		for m in target.members:
			if not m.alive() or m.state == Prey.CHARGE: continue
			var v := m.p2() - _p(me); var s := (v.length() + maxf(m.fwd().dot(v.normalized()), -0.5) * m.speed * 0.8) * (0.7 if m == old else 1.0)
			if s < bd: bd = s; goal = m
	if goal == null: _enter(FOLLOW); return
	var held := goal.state == Prey.HELD; var d := goal.p2().distance_to(_p(me)); var to := goal.p2() + goal.fwd() * goal.speed * clampf(d / 14.0, 0.0, 1.2) - _p(me)
	_go(to, "trot" if me.winded or held and d < 4.0 else "run"); _look = goal.position - me.position
	if me.hunt.prompt.begins_with("E"): me.auto.attack = true
	if not held and (me.winded or _t > 18.0 or d > 95.0): _enter(FOLLOW); _tell(_say("They got away from him", "They got away from her"))

var _guard := 0.0           # seconds spent keeping meat for the cubs
## Hungry young who could still come to this meat.
func _awaited(c: Prey) -> bool:
	if me.male or duty or c == null or prides == null or prides.life == null: return false
	for q: Cub in prides.life.cubs: if q.age >= Cub.DEN_AGE and q.me.health > 0.0 and q.me.hunt.food < 0.5 and q.order != Cub.WAIT and q.me.position.distance_to(c.position) < 300.0: return true
	return false
func _feast() -> void:
	var c := _carcass()
	if own and c != null and c.state == Prey.DEAD and me.hunt.food >= 0.5 and _guard < 110.0 and _awaited(c):      # she has had enough to go on: the rest is for them
		_guard += get_physics_process_delta_time(); if me.hunt.state == Hunt.EAT: me.hunt.let_go()
		var away := c.p2() - _p(me); _look = c.position - me.position
		if away.length() > 7.0: _go(away, "walk")
		elif away.length() < 3.2: _go(-away, "walk", 0.6)
		else: me.pose = 1
		return
	if c == null or me.hunt.food >= 0.97 or not own and c.position.distance_to(boss.position) > 32.0 and _t > 6.0: _enter(FOLLOW); return
	if me.hunt.state == Hunt.EAT:
		me.auto.eat = true; if me.male and boss.hunt.state == Hunt.EAT and boss.hunt.prey == c: boss.hunt.share = 0.7      # he takes the best of it
		return
	var him := boss if boss.male else other.me if other and other.me.male and not other.gone else null
	if not me.male and him and him.hunt.state in [Hunt.FINISH, Hunt.EAT] and him.hunt.prey == c and him.hunt.food < 0.75 and me.hunt.food > 0.12:      # the male eats first
		_t = 0.0; var gap := c.p2() - _p(me); _look = c.position - me.position; if gap.length() > 6.0: _go(gap, "walk")
		else: me.pose = 1
		return
	var mid := c.nearest(me.global_position); var d := Vector2(mid.x, mid.z) - _p(me); _look = mid - me.position
	# eat from the side the male has left free
	var free := Vector2(mid.x, mid.z) - _p(boss); var spot := Vector2(mid.x, mid.z) + free.normalized() * 1.7 if free.length() < 2.6 else _p(me) + d
	if d.length() < 1.75 and (free.length() > 2.6 or d.normalized().dot(free.normalized()) < 0.35) and c.state == Prey.DEAD: me.auto.eat = true; _go(d, "walk", 0.3)
	else:
		var to := spot - _p(me)
		if d.length() < 2.4 and to.length() > 1.0: to += -d.normalized() * 1.2      # walk round, not over
		_go(to, "trot" if d.length() > 7.0 else "walk")
