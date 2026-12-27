class_name Ally
extends Node
## A male who goes with you: a lone young male you met, or a grown son. He follows, rests when you rest, helps at a kill and fights beside you.
var me: Lion
var boss: Lion
var realm: Realm
var world: Savanna
var called := ""
var age := 3.4
var son := false
var joined := true                # false: still a stranger who keeps his distance
var slot := 0
var _hit := 0.0; var _stuck := 0.0; var _turn := 0.0; var _way := 1.0; var _t := 0.0; var _far := 0.0
func _ready() -> void: process_physics_priority = -4
var wait := false                 # told to stay at this place
var post := Vector2.ZERO; var _wait_t := 0.0
var _sic: Prey; var _sic_t := 0.0 # what he was sent after
func hold() -> bool: wait = true; post = _p(me); _wait_t = 0.0; _sic = null; me.answer(1.0); return true
func come() -> void: wait = false; _sic = null; _hurry = 20.0; me.answer(1.0)
var _hurry := 0.0
func sic(p: Prey) -> void: _sic = p; _sic_t = 30.0; wait = false
## After it; with others at his side he waits until they are in place and it runs.
func _after(dt: float) -> bool:
	_sic_t -= dt; if not is_instance_valid(_sic) or _sic_t <= 0.0: _sic = null; return false
	if _sic is Hyena:
		if not _sic.alive() or _sic.state == Prey.FLEE: _sic = null; return false
		var h := _sic.p2() - _p(me); _go(_sic.p2(), "run"); me.auto.look = (_sic.position - me.position).normalized(); if h.length() < 3.5 and _hit <= 0.0: _hit = 0.8; me.auto.attack = true
		return true
	if _sic.down() or _sic.position.distance_to(boss.position) > 230.0: _sic = null; return false
	var mine := [realm.life.mate, realm.life.sister].filter(func(m: Mate) -> bool: return m != null and not m.gone and m.target == _sic.herd and m.mode in [Mate.FLANK, Mate.READY]); if mine.size() and _sic.state != Prey.FLEE and _sic.state != Prey.HELD: _sic_t = maxf(_sic_t, 25.0); return false
	if me.winded and _sic.state != Prey.HELD: _sic = null; return false
	return _at_kill(_sic)
func _p(n: Node3D) -> Vector2: return Vector2(n.position.x, n.position.z)
func fit() -> bool: return joined and me.health > 0.35
func _go(to: Vector2, gait: String, amount := 1.0) -> void:
	var here := _p(me); var w := (to - here).normalized(); w = (w + world.avoid(here, w, me.speed)).normalized(); var dt := get_physics_process_delta_time()
	_stuck = _stuck + dt if me.is_on_wall() and me.get_real_velocity().length() < 0.3 else maxf(_stuck - dt, 0.0); _turn -= dt
	if _stuck > 0.8: _stuck = 0.0; _turn = 1.6; _way = -_way
	if _turn > 0.0: w = w.rotated(_way * 1.6)
	me.pose = 0; me.auto.y = -amount; me.auto.yaw = atan2(-w.x, -w.y); me.jogging = gait == "trot"
	if gait == "run": me.auto.sprint = true
	if gait == "stalk": me.auto.stalk = true
func _physics_process(dt: float) -> void:
	me.auto = {x = 0.0, y = 0.0}; _t += dt; _hit -= dt
	if me.health <= 0.0: me.pose = 2; return
	me.vigour = Life.vigour_at(age) * lerpf(0.65, 1.0, smoothstep(0.0, 0.6, me.health)); me.hunt.food = maxf(me.hunt.food, 0.7); me.hunt.water = maxf(me.hunt.water, 0.7)      # he looks after himself
	var v := _p(boss) - _p(me); var gap := v.length(); me.auto.look = (boss.position - me.position).normalized()
	if not joined:                                 # he watches you, and lets you come if you come quietly
		if gap < 14.0 and boss.speed > 3.0: _go(_p(me) - v, "trot")
		else: me.pose = 1 if gap > 9.0 else 0
		return
	var foes: Pride = realm.prides.hostile()
	if foes and foes.bodies.size() and _with_them(foes, gap): return
	var c := Clan.mobbing(boss)
	if c and me.health > 0.3 and gap < 400.0: _go(c.centre if gap < 30.0 else _p(boss), "run"); return
	if _sic != null and _after(dt): return
	if not wait and boss.hunt.state in [Hunt.HOLD, Hunt.FINISH, Hunt.EAT] and is_instance_valid(boss.hunt.prey) and gap < 60.0 and _at_kill(boss.hunt.prey): return
	if me.hunt.state != Hunt.NONE and me.hunt.state != Hunt.EAT: me.hunt.let_go(); me.hunt.state = Hunt.NONE
	if wait:
		_wait_t += dt; if post.distance_to(_p(me)) > 4.0: _go(post, "walk")
		else: me.pose = 2 if _wait_t > 6.0 else 1 if _wait_t > 1.5 else 0
		return
	_hurry -= dt; if _hurry > 0.0 and gap > 5.0: _go(_p(boss), "run" if gap > 14.0 and not me.winded else "trot"); return
	_follow(v, gap, dt)
## Beside you in front of strangers; on them when it comes to blows, the males first.
func _with_them(p: Pride, gap: float) -> bool:
	var best: Lion = null; var bd := 48.0
	for b in p.bodies: if b.me.health > 0.0: var d := b.me.position.distance_to(me.position) - (8.0 if b.card.male else 0.0); if d < bd and not b.broken(): bd = d; best = b.me
	if best == null: return false
	var v := _p(best) - _p(me)
	if me.health < 0.35: _go(_p(me) - v, "run" if v.length() < 25.0 and not me.winded else "trot"); return true
	me.auto.look = (best.position - me.position).normalized()
	if p.mood != Pride.FIGHT:
		if gap > 7.0: return false
		if absf(angle_difference(me.heading, atan2(-v.x, -v.y))) > 0.5: _go(_p(best), "walk", 0.3)
		else: me.pose = 0
		if _t > 9.0 and randf() < dt_chance(0.12): _t = 0.0; me.auto.roar = true
		return true
	if v.length() > 1.75: _go(_p(best), "run" if v.length() > 7.0 and not me.winded else "trot")
	else:
		_go(_p(best), "walk", 0.12)
		if _hit <= 0.0: _hit = randf_range(1.1, 1.8); me.auto.attack = true
	return true
func dt_chance(per_second: float) -> float: return per_second * get_physics_process_delta_time()
## He hangs on to what you hold, and eats with you.
func _at_kill(m: Prey) -> bool:
	var q := m.nearest(me.global_position + Vector3.UP * 0.4); var v := Vector2(q.x, q.z) - _p(me); me.auto.look = (q - me.position).normalized()
	if me.hunt.state == Hunt.HOLD: me.auto.eat = true; me.auto.attack = Engine.get_physics_frames() % 50 == slot * 9; return true
	if me.hunt.state == Hunt.FINISH: return true
	if m.down():
		if v.length() > 1.7: _go(Vector2(q.x, q.z), "trot" if v.length() > 9.0 else "walk")
		else: me.pose = 0; me.auto.eat = m.state == Prey.DEAD
		return true
	if m.holders.size() > 2: return false
	_go(Vector2(q.x, q.z), "run" if v.length() > 4.0 else "trot"); if me.hunt.prompt.begins_with("E"): me.auto.attack = true
	return true
func _follow(v: Vector2, gap: float, dt: float) -> void:
	_far = _far + dt if gap > 120.0 else 0.0
	if gap > 260.0 or _far > 6.0: _catch_up()
	var low := boss.rig.stalk > 0.5; var back := Vector2(sin(boss.heading), cos(boss.heading)); var side := Vector2(back.y, -back.x) * (1.0 if slot % 2 else -1.0); var to := _p(boss) + back * (2.6 + slot) + side * 3.4; var d := to.distance_to(_p(me))
	if low and gap < 22.0: me.auto.stalk = true; if gap > 9.0: _go(to, "stalk"); return
	if boss.pose == 2 and gap < 11.0: me.pose = 2; return
	if boss.pose == 1 and gap < 9.0: me.pose = 1; return
	if boss.speed < 0.5 and gap < 6.5: me.pose = 0; return
	if d > 1.6: _go(to, "run" if (gap > 26.0 or boss.speed > 7.0) and not me.winded else "trot" if gap > 9.0 or boss.speed > 2.6 else "walk")
	elif v.length() > 0.0: me.pose = 0
## Out of sight he comes after you unseen, so that nobody is left behind.
func _catch_up() -> void:
	var cam := me.get_viewport().get_camera_3d()
	for i in 10:
		var b := _p(boss) + Vector2.from_angle(randf() * TAU) * randf_range(38.0, 60.0)
		if cam and not cam.is_position_in_frustum(Vector3(b.x, world.ground(b.x, b.y) + 0.5, b.y)) and world.is_free(b, 1.0) and Savanna.inside(b, 20.0) and Savanna.pool_dist(b) > 15.0: me.global_position = Vector3(b.x, world.ground(b.x, b.y) + 0.1, b.y); me._safe = me.global_position; me.rig.reset_pose(); _far = 0.0; return
