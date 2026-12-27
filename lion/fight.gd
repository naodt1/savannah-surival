class_name Fight
extends Node
## How lions fight each other. Mostly they do not: they stand face to face, growl and circle. Then a burst of a few seconds, paws at the
## face, both up on their hind legs, wrestling, until one is thrown on his back or they break apart and stand off again, panting.
## Two against one, one keeps his face busy and the other goes for the rump. Who has had enough lies low, and is let go.
enum {FREE, REAR, DOWN, BITE, YIELD}
enum {STARE, BURST, BREAK}
const GAP := 1.32                 # how far apart they stand, up on their hind legs
var me: Lion
var foe: Lion                     # who he faces
var state := FREE
var t := 0.0
var long := 0.0
var lead := false                 # of two that wrestle, one keeps the score
var score := 0.0                  # -1 he is thrown .. 1 he throws the other
var luck := 0.0                   # who has the better grip this time
var effort := 0.0                 # the player puts his weight into it
var tufts := 0.0
var prize: Lion                   # leapt at
var _beat := 0.0; var _hold := 0.0; var _spent := 0.0; var _voice: AudioStreamPlayer3D; var _growl_t := 0.0
static var _hair: Array[CPUParticles3D] = []

func _ready() -> void:
	_voice = AudioStreamPlayer3D.new(); _voice.max_db = 3.0; _voice.unit_size = 13.0; _voice.position = Vector3(0, 0.9, -0.8); me.add_child.call_deferred(_voice)
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func at(l: Lion) -> Vector2: return Vector2(l.position.x, l.position.z)
func ahead(l: Lion) -> Vector2: return Vector2(-sin(l.heading), -cos(l.heading))
func busy() -> bool: return state != FREE
func able(l: Lion) -> bool: return is_instance_valid(l) and l.is_inside_tree() and l.health > 0.0 and not l.held and not l.springing and l.hunt.state == Hunt.NONE and l.is_on_floor() and not (Lion.away and l.side == 0) and not l.rig.shaking()
## Weight, build, age, breath and wounds, all in one number.
func power() -> float:
	var hp := me.health; if me.cam: var L := prides(); hp = L.life.health if L and L.life else 1.0
	return pow(me.size, 2.0) * (1.0 if me.male else 0.72) * (1.0 + 0.14 * float(me.rig.genes.get("build", 0.0))) * me.vigour * lerpf(0.55, 1.0, me.stamina) * lerpf(0.6, 1.0, hp)
func prides() -> Prides: return get_tree().get_first_node_in_group("prides") if is_inside_tree() else null
func say(kind: String, db := 0.0) -> void:
	if _voice.playing or me.rig.is_roaring() or not _voice.is_inside_tree(): return
	_voice.stream = load("res://audio/%s%d.wav" % [kind, randi_range(1, 4 if kind == "fight" else 3)]); _voice.pitch_scale = me.voice * randf_range(0.93, 1.06); _voice.volume_db = db; _voice.play()
## Everything as before the fight: a new place, a loaded game, a body put away.
func reset() -> void:
	state = FREE; foe = null; prize = null; score = 0.0; t = 0.0; _spent = 0.0; _phase = STARE; _pt = 0.0; me._shove = Vector3.ZERO
	var r := me.rig; r.fell = 0.0; r.belly = 0.0; r.thrash = 0.0; r.limp = 0.0; r.menace = 0.0; r.cower = 0.0; r.maul = 0.0; r.grab = 0.0
func _enter(s: int, secs: float) -> void: state = s; t = 0.0; long = secs; _beat = 0.0

# ---------------------------------------------------------------- the player, face to face
## The lion he squares up to: from then on he keeps his face to it, and the stick moves him round it.
func square() -> Lion:
	if me.auto.has("face"): return me.auto.face if is_instance_valid(me.auto.face) else null
	if me.cam == null or me.lock != null or Lion.away or me.cub: return null
	if me._pressed("sprint") and not me.winded: foe = null; return null
	var p := prides(); if p == null: foe = null; return null
	var h := p.hostile(); if h == null or h.mood == Pride.WARN and p.fight_t <= 0.0: foe = null; return null
	var best: Lion = null; var bd := 7.5
	for b in h.bodies:
		if b.me.health <= 0.0 or b.fled: continue
		var d := at(b.me).distance_to(at(me)) - (1.6 if b.me == foe else 0.0); if d < bd: bd = d; best = b.me
	foe = best; return best
## What E does against a lion close by. True if it was more than a blow of the paw.
func strike() -> bool:
	var o := near(2.7); if o == null: return false
	var v := at(o) - at(me); var d := v.length()
	if o.fight.state == DOWN and d < 2.3: return bite(o)
	if d < 2.4 and ahead(o).dot(v / maxf(d, 0.01)) > 0.45 and ahead(me).dot(v / maxf(d, 0.01)) > 0.35 and me._stagger <= 0.0: return bite(o)
	if d > 1.55 and me.speed < 6.0 and me.is_on_floor(): var u := v / d; me._shove += Vector3(u.x, 0, u.y) * minf((d - 1.4) * 2.6, 3.2)      # a step into the blow
	return false
func near(reach: float) -> Lion:
	var best: Lion = null; var bd := reach
	for o: Lion in get_tree().get_nodes_in_group("lions"):
		if o.side == me.side or o.health <= 0.0 or o.cub or absf(o.position.y - me.position.y) > 1.4: continue
		var d := at(o).distance_to(at(me)); if d < bd: bd = d; best = o
	return best
## Holding E face to face: up on the hind legs.
func hold(dt: float, on: bool) -> void:
	_hold = _hold + dt if on else 0.0
	if _hold > 0.32 and me._stagger <= 0.0: var o := near(2.3); if o and faces(me, o) and faces(o, me): _hold = 0.0; rear_up(o)
func faces(a: Lion, b: Lion) -> bool: return ahead(a).dot((at(b) - at(a)).normalized()) > 0.55
func prompt() -> String:
	match state:
		REAR: return "E   throw him over" if foe == null or foe.male else "E   throw her over"
		DOWN: return "E   kick free"
		BITE: return ""
	if foe == null or not is_instance_valid(foe): return ""
	var o := near(2.7); if o: 
		if o.fight.state == DOWN: return "E   bite"
		var v := (at(o) - at(me)).normalized(); if ahead(o).dot(v) > 0.45: return "E   bite his back" if o.male else "E   bite her back"
		return "E   strike     hold E   wrestle"
	return "Space   leap     R   roar" if at(foe).distance_to(at(me)) > 2.7 else "E   strike"

# ---------------------------------------------------------------- wrestling
func rear_up(o: Lion, first := 0.0) -> bool:
	if state != FREE or o.fight.state != FREE or not able(me) or not able(o) or me.cub or o.cub or _spent > 0.0 or o.fight._spent > 0.0: return false
	var secs := randf_range(1.7, 3.0)
	for q: Array in [[self, o], [o.fight, me]]: var f: Fight = q[0]; f.foe = q[1]; f._enter(REAR, secs); f.effort = 0.0; f.me.pose = 0; f.me._hush(); f.me.springing = false; f.me.quarry = null
	lead = true; o.fight.lead = false; luck = randf_range(-0.62, 0.62); score = first; o.fight.score = -first; say("fight"); o.fight._growl_t = randf_range(0.5, 1.1); return true
func _wrestle(dt: float) -> void:
	if not is_instance_valid(foe) or foe.fight.state != REAR or foe.fight.foe != me or at(foe).distance_to(at(me)) > 3.4 or foe.health <= 0.0 or me.health <= 0.0: _drop(); return
	var v := at(foe) - at(me); var d := maxf(v.length(), 0.01); var u := v / d; var r := me.rig
	me.heading = lerp_angle(me.heading, atan2(-u.x, -u.y), 1.0 - exp(-8.0 * dt)); me.rotation.y = me.heading
	r.grab = move_toward(r.grab, 1.0, dt * 3.4); r.grab_lift = lerpf(r.grab_lift, 2.7, 1.0 - exp(-8.0 * dt)) if r.grab > 0.3 else 2.7; r.menace = 1.0
	# round each other's necks, and one paw after the other at the face
	var side := Vector3(-u.y, 0, u.x); var k := Time.get_ticks_msec() * 0.001 * 7.6 + (0.0 if lead else 1.9); var neck := foe.rig.point("chest").lerp(foe.rig.head_position(), 0.45); var face := foe.rig.head_position()
	r.grab_r = neck.lerp(face, 0.9 * maxf(sin(k), 0.0)) + side * 0.16 * foe.size; r.grab_l = neck.lerp(face, 0.9 * maxf(-sin(k), 0.0)) - side * 0.16 * foe.size; r.look_dir = (face - r.head_position()).normalized()
	var gap := GAP * (me.size + foe.size) * 0.5; var w := -score * 0.55 + (0.35 * sin(t * 2.1)) * (1.0 if lead else -1.0)      # the weaker one is pushed back
	me.velocity.x = u.x * (d - gap) * 3.0 - u.x * w * 1.1; me.velocity.z = u.y * (d - gap) * 3.0 - u.y * w * 1.1
	me.stamina = maxf(me.stamina - dt * 0.055, 0.0); effort = maxf(effort - dt * 1.5, 0.0); _growl_t -= dt
	if _growl_t <= 0.0: _growl_t = randf_range(1.4, 2.4); say("fight", -2.0)
	if not lead: return
	var a := power() * (1.0 if me.cam == null else 0.80 + 0.75 * effort); var b := foe.fight.power() * (1.0 if foe.cam == null else 0.80 + 0.75 * foe.fight.effort)
	score += dt * (2.8 * (a - b) / maxf(a + b, 0.01) + luck + 0.55 * sin(t * 3.7 + float(get_instance_id() % 7))); foe.fight.score = -score; _beat -= dt
	if _beat <= 0.0 and t > 0.3:
		_beat = randf_range(0.30, 0.46); var mine := randf() < a / maxf(a + b, 0.01); var by := me if mine else foe; var to := foe if mine else me
		_land(by, to, 0.017, false); to.rig.reel(1.0 if randf() < 0.5 else -1.0, 3.2)
	var f := foe
	if score >= 1.0: f.fight.state = FREE; f.fight.thrown(me); _won()
	elif score <= -1.0: state = FREE; thrown(f); f.fight._won()
	elif t > long: _drop(); f.fight._drop()
func _won() -> void: state = FREE; t = 0.0; _spent = 1.6; me.rig.land(1.6); _phase = BURST; _pt = 1.6
## Nobody won: down on four paws, a few steps apart, breathing hard.
func _drop() -> void:
	if state != REAR: return
	state = FREE; t = 0.0; _spent = 2.2; me.rig.land(2.0); _phase = BREAK; _pt = randf_range(0.7, 1.4)
	if is_instance_valid(foe): var u := (at(me) - at(foe)).normalized(); me._shove = Vector3(u.x, 0, u.y) * 2.6
	me._breathe(true, -6.0)

# ---------------------------------------------------------------- thrown over
func thrown(by: Lion) -> void:
	if me.cub or me.health <= 0.0: return
	if state == DOWN: return
	me.hunt.let_go(); me.hunt.state = Hunt.NONE; me.pose = 0; me.springing = false; me.speed = 0.0; me._hush(); foe = by; _enter(DOWN, randf_range(1.35, 2.0) / clampf(me.vigour, 0.6, 1.1)); var u := (at(me) - at(by)).normalized(); me._shove = Vector3(u.x, 0, u.y) * 3.0
	var r := me.rig; r.fell_side = 1.0 if randf() < 0.5 else -1.0; r.belly = 0.0; r.cower = 0.0; r.maul = 0.0; r.land(2.0); me._stagger = 0.0; say("fight", -1.0); _land(by, me, 0.022, false)
	for i in 4: get_tree().call_group("dust", "puff", me.position + Vector3(randf_range(-0.7, 0.7), 0.1, randf_range(-0.7, 0.7)), 1.0)
	me._play_step(1.0); if by.cam: by.cam.kick = 0.8
	if me.cam: me.cam.kick = 1.0
func _lying(dt: float) -> void:
	var r := me.rig; r.grab = move_toward(r.grab, 0.0, dt * 6.0); r.menace = 1.0; me.velocity.x = 0.0; me.velocity.z = 0.0
	if t < long:
		r.fell = move_toward(r.fell, 1.0, dt * 3.8); r.belly = move_toward(r.belly, 1.0 if t > 0.30 and t < long - 0.35 else 0.0, dt * 3.2); r.thrash = move_toward(r.thrash, 1.0 if t > 0.25 else 0.3, dt * 4.0)
		if is_instance_valid(foe): r.look_dir = (foe.rig.head_position() - r.head_position()).normalized()
		_beat -= dt; if _beat <= 0.0 and t > 0.4:                        # on his back all four paws are weapons
			_beat = randf_range(0.42, 0.7); var o := near(1.9); if o and randf() < 0.65: _land(me, o, 0.013, false)
	else:
		r.thrash = move_toward(r.thrash, 0.0, dt * 5.0); r.belly = move_toward(r.belly, 0.0, dt * 5.0); r.fell = move_toward(r.fell, 0.0, dt * 2.7)
		if r.fell <= 0.0: state = FREE; t = 0.0; _spent = 1.2; _phase = BREAK; _pt = randf_range(0.8, 1.5); r.land(1.2)
func kick() -> void: long = maxf(long - 0.16, minf(t, long)); me.stamina = maxf(me.stamina - 0.012, 0.0)

# ---------------------------------------------------------------- teeth
## Into the neck of one that lies there, or from behind into rump and back.
func bite(o: Lion) -> bool:
	if state != FREE or not able(me) or o.fight.state == REAR or _spent > 0.0 and o.fight.state != DOWN: return false
	foe = o; _enter(BITE, 1.5 if o.fight.state == DOWN else 0.95); me.pose = 0; me._hush(); me.growl("snarl", 1.0); return true
func _biting(dt: float, holding: bool) -> void:
	var r := me.rig; var o := foe
	if not is_instance_valid(o) or o.health <= 0.0 or at(o).distance_to(at(me)) > 3.0 or t > long or o.fight.state == REAR or me.cam != null and not holding and t > 0.45: _let_go(); return
	var down := o.fight.state == DOWN; var v := at(o) - at(me); var d := maxf(v.length(), 0.01); var b := Basis(Vector3.UP, o.heading)
	if not down and faces(o, me): _let_go(); return                      # he has come round
	var mark := o.rig.point("neck1") if down else o.rig.point("pelvis") + Vector3.UP * 0.10 * o.size; var u := flat(mark - me.position); var far := u.length(); u = u / maxf(far, 0.01)
	me.heading = lerp_angle(me.heading, atan2(-u.x, -u.y), 1.0 - exp(-10.0 * dt)); me.rotation.y = me.heading; var want := (1.12 if down else 1.05) * me.size
	me.velocity.x = clampf((far - want) * 6.0, -4.0, 5.0) * u.x + o.velocity.x * 0.8; me.velocity.z = clampf((far - want) * 6.0, -4.0, 5.0) * u.y + o.velocity.z * 0.8
	var near_ := far < want + 0.45; r.look_dir = (mark - r.head_position()).normalized(); r.maul = move_toward(r.maul, 1.0 if near_ else 0.0, dt * 6.0); r.menace = 0.6
	if down: r.feed = move_toward(r.feed, 0.62, dt * 4.0); r.chewing = false; r.grab = move_toward(r.grab, 0.0, dt * 4.0)
	else:                                                         # forepaws on his back
		r.grab = move_toward(r.grab, 0.85, dt * 6.0); r.grab_lift = -0.5; r.grab_r = mark + b.x * 0.17 * o.size; r.grab_l = mark - b.x * 0.17 * o.size; o.speed = minf(o.speed, 5.0)
	_beat -= dt
	if near_ and _beat <= 0.0 and t > 0.18:
		_beat = 0.36; _land(me, o, 0.034 if down else 0.027, true); o.rig.reel(1.0 if randf() < 0.5 else -1.0, 1.5); me.rig.gore = minf(me.rig.gore + 0.10, 0.6); if me.cam: me.cam.kick = 0.35
		if o.fight.state == FREE and o.fight.foe == null: o.fight.foe = me
func _let_go() -> void: state = FREE; t = 0.0; _spent = 0.55; _phase = BREAK if randf() < 0.6 else BURST; _pt = randf_range(0.4, 1.0)

# ---------------------------------------------------------------- the leap
## He jumps at a lion a few metres off.
func leap_at() -> Lion:
	var o := square() if foe == null else foe; if o == null or not is_instance_valid(o): o = near(8.0)
	if o == null or o.health <= 0.0 or _spent > 0.0: return null
	var v := at(o) - at(me); var d := v.length(); return o if d > 1.8 and d < 8.5 and ahead(me).dot(v / d) > 0.5 else null
func lands() -> void:
	var o := prize; prize = null; if not is_instance_valid(o) or o.health <= 0.0 or o.fight.state == DOWN: return
	var u := (at(o) - at(me)).normalized(); var front := ahead(o).dot(-u); me.springing = false; me.velocity.y = minf(me.velocity.y, 0.0); me.stamina = maxf(me.stamina - 0.07, 0.0)
	var chance := clampf(0.5 * power() / maxf(o.fight.power(), 0.05) + (0.0 if front > 0.5 else 0.3), 0.1, 0.92)
	if o.fight.state == REAR: _land(me, o, 0.03, false); return
	if randf() < chance * (0.55 if front > 0.5 else 1.0): o.fight.thrown(me); me.speed = 1.0; _won(); return
	if not (front > 0.5 and rear_up(o, 0.35)): _land(me, o, 0.045, false); o._shove += Vector3(u.x, 0, u.y) * 2.4; me.speed = 1.0

# ---------------------------------------------------------------- giving up
func give_up(to: Lion) -> void:
	if state == REAR or state == DOWN or state == YIELD: return
	foe = to; _enter(YIELD, randf_range(1.3, 2.4)); me.growl("snarl", 0.0)
func _low(dt: float) -> void:
	var r := me.rig; r.menace = 1.0; r.cower = move_toward(r.cower, 1.0 if t < long else 0.0, dt * (3.4 if t < long else 5.0)); r.grab = move_toward(r.grab, 0.0, dt * 6.0); me.velocity.x = 0.0; me.velocity.z = 0.0
	if is_instance_valid(foe):
		var v := at(foe) - at(me); me.heading = lerp_angle(me.heading, atan2(-v.x, -v.y), 1.0 - exp(-3.0 * dt)); me.rotation.y = me.heading; r.look_dir = (foe.rig.head_position() - r.head_position() + Vector3.DOWN * 0.3).normalized()
		if t > 0.7 and v.length() > 8.0 or foe.rig._swipe >= 0.0 and v.length() < 2.4 and t > 0.25: long = minf(long, t)
	if t >= long and r.cower <= 0.3: state = FREE

# ---------------------------------------------------------------- every moment
## True while the fight has hold of the body.
func step(dt: float, press: bool, holding: bool) -> bool:
	var r := me.rig; t += dt; _spent -= dt; r.limp = move_toward(r.limp, 1.0 if me.health <= 0.0 and me.cam == null else 0.0, dt * 1.6)
	if me.health <= 0.0 and me.cam == null:                         # dead: he falls on his side and stays there
		if state == REAR and is_instance_valid(foe): foe.fight._drop()
		state = FREE; r.fell = move_toward(r.fell, 1.0, dt * 2.6); r.belly = move_toward(r.belly, 0.0, dt * 2.0); r.thrash = move_toward(r.thrash, 0.0, dt * 1.2); r.menace = 0.0; r.cower = 0.0; r.maul = 0.0; r.grab = move_toward(r.grab, 0.0, dt * 4.0); me.velocity.x = 0.0; me.velocity.z = 0.0; return true
	if state != FREE and me.cam and prides() and prides().life.over:
		if is_instance_valid(foe): foe.fight._drop()
		reset()
	if state != FREE and (me.held or Lion.away and (me.side == 0 or is_instance_valid(foe) and foe.side == 0)): state = FREE
	if state != FREE and r.sit + r.lie > 0.0: r.sit = move_toward(r.sit, 0.0, dt * 4.0); r.lie = move_toward(r.lie, 0.0, dt * 4.0)
	match state:
		FREE:
			var o: Lion = foe if is_instance_valid(foe) and at(foe).distance_to(at(me)) < 9.0 and foe.health > 0.0 else null
			r.menace = move_toward(r.menace, 1.0 if o and me.auto.get("face") == o or o and me.cam else 0.0, dt * 1.8); r.cower = move_toward(r.cower, 0.0, dt * 3.0); r.maul = move_toward(r.maul, 0.0, dt * 6.0); r.thrash = move_toward(r.thrash, 0.0, dt * 4.0); r.belly = move_toward(r.belly, 0.0, dt * 4.0); r.fell = move_toward(r.fell, 0.0, dt * 2.6)
			if o and not me.springing:                               # chest to chest, not one inside the other
				var v := at(me) - at(o); var gap := v.length(); var want := (1.55 if faces(me, o) and faces(o, me) else 1.15) * (me.size + o.size) * 0.5
				if gap < want and gap > 0.05 and o.fight.state == FREE: v = v / gap * (want - gap) * 26.0 * dt; me._shove.x += v.x; me._shove.z += v.y
			if r.menace > 0.9: _growl_t -= dt; if _growl_t <= 0.0: _growl_t = randf_range(3.6, 7.0); say("threat", -3.0)
			return r.fell > 0.0
		REAR: if press: effort = minf(effort + 0.34, 1.0); me.stamina = maxf(me.stamina - 0.008, 0.0)
		DOWN: if press and t > 0.2: kick()
	match state:
		REAR: _wrestle(dt)
		DOWN: _lying(dt)
		BITE: _biting(dt, holding)
		YIELD: _low(dt)
	return true
func _land(by: Lion, to: Lion, harm: float, teeth: bool) -> void:
	var p := prides(); if p: p.deal(by, to, harm * randf_range(0.75, 1.3), Vector3.ZERO, teeth)
	fluff(to)
## Hair flies: a tuft of the mane, or of the coat.
func fluff(l: Lion) -> void:
	if DisplayServer.get_name() == "headless" or randf() < 0.35: return
	_hair = _hair.filter(func(q: Variant) -> bool: return is_instance_valid(q)); var p: CPUParticles3D
	if _hair.size() < 6:
		p = CPUParticles3D.new(); p.amount = 14; p.lifetime = 1.7; p.one_shot = true; p.explosiveness = 0.95; p.emitting = false; var q := QuadMesh.new(); q.size = Vector2(0.004, 0.075); var m := StandardMaterial3D.new(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = true; m.roughness = 1.0; q.material = m; p.mesh = q
		p.direction = Vector3.UP; p.spread = 80.0; p.initial_velocity_min = 0.5; p.initial_velocity_max = 1.9; p.gravity = Vector3(0.3, -1.5, 0.1); p.damping_min = 1.2; p.damping_max = 2.4; p.angle_min = -180.0; p.angle_max = 180.0; p.angular_velocity_min = -220.0; p.angular_velocity_max = 220.0; p.particle_flag_rotate_y = true; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.16; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; get_tree().root.add_child(p); _hair.append(p)
	else: p = _hair.pop_front(); _hair.append(p)
	var c: Color = Genes.mane_colours(l.rig.genes)[1] if l.male else Color(0.62, 0.47, 0.30); p.color = c; p.global_position = l.rig.point("neck1"); p.restart()

# ---------------------------------------------------------------- how the others fight
var _phase := STARE; var _pt := 0.0; var _turn := 1.0; var _blow := 0.0; var _flank := false; var _check := 0.0; var _wild := 0.0
func _go(to: Vector2, gait: String, o: Lion, amount := 1.0) -> void:
	var here := at(me); var w := (to - here).normalized(); w = (w + prides().world.avoid(here, w, me.speed)).normalized(); me.pose = 0; me.auto.y = -amount; me.auto.yaw = atan2(-w.x, -w.y); me.jogging = gait == "trot"
	if gait == "run": me.auto.sprint = true
	elif o: me.auto.face = o
## A friend already keeps the other's face busy: then he goes round behind.
func _second(o: Lion) -> bool:
	var mine := ahead(o).dot((at(me) - at(o)).normalized())
	for q: Lion in get_tree().get_nodes_in_group("lions"):
		if q == me or q.side != me.side or q.cub or q.health <= 0.0 or q.fight.foe != o or at(q).distance_to(at(o)) > 4.5: continue
		if q.fight.state == REAR or ahead(o).dot((at(q) - at(o)).normalized()) > mine: return true
	return false
## Steers the body in a fight with this lion, once it is close. The keys are left in me.auto.
func wage(o: Lion, dt: float) -> void:
	foe = o; if state != FREE: return
	var v := at(o) - at(me); var d := maxf(v.length(), 0.01); var u := v / d; _pt -= dt; _blow -= dt; _check -= dt; me.auto.face = o; me.pose = 0; var keen := clampf(power() / maxf(o.fight.power(), 0.05), 0.5, 1.6)
	if _check <= 0.0: _check = 0.5; _flank = _second(o); if randf() < 0.12: _turn = -_turn
	if o.fight.state == DOWN and o.fight.t > 0.35:                     # he is on his back: now
		if d < 2.1: bite(o)
		else: _go(at(o), "trot", o)
		return
	if o.fight.state == YIELD:                                         # that is enough: he stands over him and growls
		if d < 2.6: _go(at(me) - u * 3.0, "walk", o, 0.6)
		return
	if _flank and not o.cub:
		var back := at(o) - ahead(o) * 1.5; var gap := back.distance_to(at(me)); var behind := ahead(o).dot(u) > 0.45
		if behind and d < 2.3 and _spent <= 0.0: bite(o); return
		var side := signf(ahead(o).cross(-u)); if side == 0.0: side = _turn
		if behind or o.fight.state == REAR and gap < 3.0: _go(back, "trot", o)
		else: _go(at(o) + (-u).rotated(side * 0.9) * 3.2, "trot", o)      # round him, out of reach of his paws
		return
	match _phase:
		STARE:                                                       # 3 or 4 m apart, slowly round each other, growling
			var keep := 3.3 * me.size; var to := at(o) + (-u).rotated(_turn * 0.42) * keep
			if d < 2.0: _go(at(me) - u * 2.0, "walk", o)
			elif d > keep + 1.6: _go(at(o), "trot", o)
			else: _go(to, "walk", o, 0.75)
			if o.fight._phase == BURST and o.cam == null and d < 2.6 and _pt > 0.4: _pt = 0.0
			if _pt <= 0.0: _phase = BURST; _pt = randf_range(1.5, 2.9); _wild = randf(); _blow = randf_range(0.0, 0.25)
			elif o.cam and o.rig._swipe >= 0.0 and d < 2.5: _phase = BURST; _pt = randf_range(1.2, 2.4); _wild = randf()
		BURST:                                                       # in: two to four blows, or up and wrestle, or a leap
			if d > 3.6 and d < 7.0 and _wild > 0.80 and _spent <= 0.0 and me.stamina > 0.3 and o.fight.state == FREE: _wild = 0.0; me.auto.y = -1.0; me.auto.yaw = atan2(-u.x, -u.y); me.auto.jump = true; return
			if d > 1.75 * me.size: _go(at(o), "run" if d > 5.0 and not me.winded else "trot", o)
			else:
				if _wild < (0.50 if me.male and o.male else 0.22) and _spent <= 0.0 and _blow <= 0.1: _wild = 1.0; if rear_up(o): return
				if _blow <= 0.0: _blow = randf_range(0.46, 0.62) if randf() < 0.62 else randf_range(0.8, 1.2); me.auto.attack = true
				if d < 1.25: _go(at(me) - u, "walk", o, 0.4)
			if _pt <= 0.0: _phase = BREAK; _pt = randf_range(0.8, 1.7) / keen
		BREAK:                                                       # back out of reach, and get some breath
			if d < 3.6: _go(at(me) - u.rotated(_turn * 0.5) * 3.0, "walk", o)
			if _pt <= 0.0: _phase = STARE; _pt = randf_range(1.0, 3.2) / keen
