class_name Prey
extends Node3D
## One grazing animal: senses the lion, grazes, watches, flees or charges, and can be brought down.
enum {GRAZE, ALERT, FLEE, CHARGE, HELD, DYING, DEAD}
const PLURAL := {wildebeest = "wildebeest", buffalo = "buffalo", zebra = "zebras", impala = "impala", warthog = "warthogs", hyena = "hyenas", elephant = "elephants", giraffe = "giraffes", rhino = "rhinos", leopard = "leopards", cheetah = "cheetahs", cattle = "cattle"}
const KIND := {
	wildebeest = {top = 14.0, accel = 5.0, turn = 12.0, flight = 1.0, hold = 4.2, drain = 0.17, brave = 0.0, meat = 2.2, voice = "gnu", scale = [0.92, 1.05]},
	buffalo = {top = 11.2, accel = 3.6, turn = 9.0, flight = 0.72, hold = 8.5, drain = 0.31, brave = 0.45, meat = 5.0, voice = "bellow", scale = [0.92, 1.04]},
	zebra = {top = 14.4, accel = 4.6, turn = 10.5, flight = 0.95, hold = 5.0, drain = 0.20, brave = 0.0, meat = 2.8, voice = "zebra", scale = [0.94, 1.04]},
	impala = {top = 15.2, accel = 6.2, turn = 14.5, flight = 0.98, hold = 1.7, drain = 0.08, brave = 0.0, meat = 0.6, voice = "impala", scale = [0.90, 1.04], leap = 0.55},
	warthog = {top = 12.4, accel = 5.6, turn = 13.0, flight = 0.85, hold = 2.2, drain = 0.12, brave = 0.0, meat = 0.7, voice = "warthog", scale = [0.86, 1.08]},
	hyena = {top = 13.2, accel = 4.6, turn = 12.0, flight = 0.6, hold = 2.6, drain = 0.17, brave = 0.0, meat = 0.5, voice = "whoop", scale = [0.93, 1.04], calm = 34.0},
	elephant = {top = 6.8, accel = 2.6, turn = 4.2, flight = 0.7, hold = 60.0, drain = 1.5, brave = 1.0, meat = 14.0, voice = "elephant", scale = [0.92, 1.03], pace = 1.3, walks = 2.4},
	giraffe = {top = 13.0, accel = 3.4, turn = 6.5, flight = 1.25, hold = 9.0, drain = 0.36, brave = 0.0, meat = 7.0, voice = "snort", scale = [0.90, 1.05], pace = 1.4, walks = 3.0, browse = true},
	rhino = {top = 11.6, accel = 4.2, turn = 5.6, flight = 0.5, hold = 26.0, drain = 1.0, brave = 1.0, meat = 7.0, voice = "rhino", scale = [0.95, 1.05]},
	leopard = {top = 14.6, accel = 7.5, turn = 14.0, flight = 0.85, hold = 3.4, drain = 0.24, brave = 0.0, meat = 0.7, voice = "leopard", scale = [0.95, 1.07], calm = 55.0},
	cheetah = {top = 26.5, accel = 9.5, turn = 17.0, flight = 1.15, hold = 1.6, drain = 0.08, brave = 0.0, meat = 0.5, voice = "cheetah", scale = [0.96, 1.03], calm = 75.0},
	cattle = {top = 9.4, accel = 3.0, turn = 8.5, flight = 0.62, hold = 5.6, drain = 0.23, brave = 0.0, meat = 4.0, voice = "bellow", scale = [0.92, 1.07], calm = 42.0},
}
var kind := "wildebeest"
var k: Dictionary
var rig: PreyRig
var herd: Herd
var state := GRAZE
var heading := 0.0
var speed := 0.0
var yaw_rate := 0.0
var aware := 0.0
var fit := 1.0
var breath := 1.0            # sprint stamina
var life := 1.0              # drains while the lion hangs on
var meat := 1.0
var brave := false
var holders: Array[Lion] = []     # lions hanging on
var foe: Lion                    # the one being charged
var dead_for := 0.0
var throat := false               # a lion ended it there
var air := 0.0                    # seconds it still has to live, once a lion has it down by the throat
var air_all := 1.0
var _loose := 0.0                 # down, but nobody holds it any more
var body: Carcass; var opened := 0.72
var carrier: Lion                 # dragging or carrying the carcass
var stored := false               # laid down in the den
var young := false                # a calf: easy meat, but not left alone
const YOUNG := {elephant = [0.42, 0.62], giraffe = [0.50, 0.66], rhino = [0.45, 0.60], cattle = [0.54, 0.64]}
const BULK := {elephant = 1.15, giraffe = 0.62, rhino = 0.80}      # how far a body lying on its side reaches out from the spine
var settle := 0.0                 # keeps the body moving for a moment after it is let go
var _goal := Vector2.ZERO
var _timer := 0.0
var _calm := 0.0
var _steer := Vector2.ZERO
var _tick := randi() % 4
var _acc := 0.0
var _juke := 0.0
var _hop := -1.0             # time into a leap, below zero when on the ground
var _hop_len := 0.7
var _voice: AudioStreamPlayer3D
var _hoof: AudioStreamPlayer3D

func _ready() -> void:
	k = KIND[kind]; rig = PreyRig.new(); rig.species = kind; rig.ground = herd.world.ground; add_child(rig); rig.hoof_landed.connect(_on_hoof)
	scale = Vector3.ONE * randf_range(k.scale[0], k.scale[1]); fit = randf_range(0.84, 1.02); brave = randf() < k.brave; meat = k.meat
	heading = randf() * TAU; rotation.y = heading; _timer = randf_range(1, 8); _goal = p2(); rig.graze = 1.0
	var horns := rig.skel.get_node_or_null("Horn")
	if kind == "impala" and horns: horns.visible = herd.members.size() % 6 == 0      # one ram, the rest are ewes
	var takes := AudioStreamRandomizer.new(); var names: Array = {whoop = ["whoop", "whoop2"], elephant = ["elephant1", "elephant2", "elephant3"]}.get(k.voice, [k.voice])
	for t: String in names: takes.add_stream(-1, load("res://audio/%s.wav" % t))
	_voice = AudioStreamPlayer3D.new(); _voice.stream = takes
	_voice.unit_size = 14.0; _voice.position.y = 1.3; add_child(_voice)
	_hoof = AudioStreamPlayer3D.new(); _hoof.stream = load("res://audio/step_hoof.wav"); _hoof.unit_size = 5.0; _hoof.max_polyphony = 3; add_child(_hoof); rig.reset_pose()
	if herd.young_at(herd.members.size()): var q: Array = YOUNG[kind]; scale = Vector3.ONE * randf_range(q[0], q[1])
	elif kind == "elephant" and herd.count == 1: scale = Vector3.ONE * randf_range(1.12, 1.2)      # an old bull, by himself
	if kind == "elephant": rig.skel.get_node("Horn").visible = herd.count == 1; rig.skel.get_node("Horn 2").visible = herd.count != 1      # herds are cows and their calves; bulls live alone
	sized()
## Its size decides whether it is a calf. Called again when a saved size has been put back.
func sized() -> void:
	young = YOUNG.has(kind) and scale.x < 0.76; k = KIND[kind]; if not young: return
	k = k.duplicate(); k.meat *= 0.22; k.hold = {elephant = 8.0, giraffe = 3.6, rhino = 5.5, cattle = 2.0}[kind]; k.drain = {elephant = 0.34, giraffe = 0.15, rhino = 0.26, cattle = 0.10}[kind]; k.top *= 0.92; meat = minf(meat, k.meat)
	for n: String in ["Horn", "Horn 2"]: var h := rig.skel.get_node_or_null(n); if h: h.visible = false      # no tusks or horns yet
## What to call it on the screen.
func title() -> String: return kind.capitalize() + (" calf" if young else "")
func girth() -> float: return (float(BULK.get(kind, rig.half_width)) if down() else rig.half_width) * (scale.x if young else 1.0)
func load_of() -> float: return float(Hunt.LOAD[kind]) * (0.30 if young else 1.0)
func p2() -> Vector2: return Vector2(position.x, position.z)
func fwd() -> Vector2: return Vector2(-sin(heading), -cos(heading))
func alive() -> bool: return state < DYING
func down() -> bool: return state >= DYING
## Closest point of the body to p, on the line from rump to neck.
func nearest(p: Vector3) -> Vector3:
	if down(): var a := rig.point("pelvis"); return Geometry3D.get_closest_point_to_segment(p, a, rig.point("neck2"))
	var f := Vector3(-sin(heading), 0, -cos(heading)); var c := position + Vector3.UP * rig.back_height * 0.75; var z := rig.size
	if BULK.has(kind): var s := scale.x; c.y = position.y + minf(rig.back_height * 0.75, 1.5) * s; return Geometry3D.get_closest_point_to_segment(p, c - f * (rig.rest[rig.id.pelvis].z + 0.15 * z) * s, c - f * rig.rest[rig.id.neck1].z * s)
	return Geometry3D.get_closest_point_to_segment(p, c - f * 0.75 * z, c + f * 0.6 * z)
func say(chance := 1.0) -> void:
	if randf() < chance and not _voice.playing: _voice.pitch_scale = randf_range(0.88, 1.12); _voice.play()
func spook(delay := 0.0) -> void:
	herd.lazy = 1
	if state == GRAZE or state == ALERT: aware = maxf(aware, 1.0); _timer = delay; _calm = 0.0; if delay <= 0.0: state = FLEE; _voice_out()
func _voice_out() -> void: say(0.35)
func _on_hoof(at: Vector3, s: float) -> void:
	if herd.cam_dist(at) > 32.0: return
	if Ripples.step(at, s, 1.3 if BULK.has(kind) else 0.8, -global_basis.z * speed): return
	_hoof.volume_db = lerpf(-20.0, -3.0, s); _hoof.pitch_scale = randf_range(0.62, 0.8) * (0.55 if BULK.has(kind) and not young else 1.0); _hoof.play()
	if s > 0.5 and randf() < 0.5: get_tree().call_group("dust", "puff", at, s)

# ---------------------------------------------------------------- senses
func _see(lion: Lion) -> float:
	var see := 34.0
	if lion.pose > 0 or lion.hunt.state == Hunt.EAT: see = 12.0
	elif lion.rig.stalk > 0.5: see = lerpf(17.0, 9.5, herd.world.cover(lion.position.x, lion.position.z))
	elif lion.speed > 6.0: see = 62.0
	elif lion.speed > 2.2: see = 44.0
	elif lion.speed < 0.2: see = 22.0
	see *= lerpf(lerpf(0.42, 0.72, Weather.moon * (1.0 - Weather.grey)), 1.0, Savanna.daylight) * (1.0 - 0.30 * Weather.rain - 0.10 * Weather.gust) * k.flight * (0.82 if state == GRAZE and rig.graze > 0.5 else 1.1)
	var to := Vector2(lion.position.x, lion.position.z) - p2()
	if fwd().dot(to.normalized()) < -0.35: see *= 0.72                           # behind its back
	return see * lion.sneak

func think(dt: float, lions: Array[Lion]) -> void:
	# watch every lion; worry most about the one that is closest for how visible it is
	var lion := lions[0]; var worst := INF; var away := Vector2.ZERO
	for l in lions:
		var v := p2() - Vector2(l.position.x, l.position.z); var r := v.length() / _see(l)
		away += v.normalized() / maxf(v.length(), 4.0)
		if r < worst: worst = r; lion = l
	if state == CHARGE and foe: lion = foe
	away = away.normalized()
	var d := p2().distance_to(Vector2(lion.position.x, lion.position.z)); var want := Vector2.ZERO; var goal := 0.0
	_timer -= dt
	if state < CHARGE: aware = minf(aware + dt * lerpf(0.35, 2.6, 1.0 - worst), 1.5) if worst < 1.0 else maxf(aware - dt * 0.10, 0.0)
	rig.alert = 0.0; rig.struggle = 0.0; rig.look_at_point = Vector3.INF; rig.thrash = 0.0; if state != HELD: rig.haul = 0.0
	match state:
		GRAZE:
			goal = _feed(dt); want = _way
			if aware > 0.35: state = ALERT; _timer = 0.0; rig.graze = 0.0; if randf() < 0.3: say()
		ALERT:
			rig.graze = 0.0; rig.alert = 1.0; rig.look_at_point = lion.position + Vector3.UP * 0.8; want = (Vector2(lion.position.x, lion.position.z) - p2()).normalized() * 0.01
			if aware >= 1.0 and _timer <= 0.0:
				if brave and d < 22.0 and d > 5.0 and herd.can_charge(): state = CHARGE; foe = lion; _timer = 5.0; say()
				elif not brave or d < 26.0: state = FLEE; _calm = 0.0; herd.alarm(self); _voice_out()
			elif aware < 0.2: state = GRAZE; _timer = randf_range(1, 4)
		FLEE:
			rig.graze = 0.0
			if herd.fright != null and is_instance_valid(herd.fright): var v := p2() - herd.fright.p2(); if v.length() < d: d = v.length(); away = v.normalized()      # not a lion this time
			if kind == "giraffe" and not young and d < 3.4 and lion.position.distance_to(position) < 3.4 and fwd().dot(away) > 0.6 and randf() < dt * 0.7 and lion.position.y - position.y < 1.2: lion.knocked(Vector3(-away.x, 0, -away.y) * 8.0, 0.18, "hoof"); say()
			want = away * (1.6 if d < 40.0 else 0.8) + herd.flow * 0.9 + (herd.centre - p2()).limit_length(20.0) * 0.022
			if d < 7.5:                                                      # jink when the lion is on its heels
				if _juke == 0.0 or randf() < dt * 0.9: _juke = -signf(_juke) if _juke != 0.0 else [-1.0, 1.0].pick_random()
				want += Vector2(-away.y, away.x) * _juke * 1.1
			else: _juke = 0.0
			goal = k.top * fit * (1.0 - 0.12 * Weather.lean) * lerpf(0.72, 1.0, smoothstep(0.0, 0.25, breath)) if d < 45.0 else k.top * 0.6
			if k.has("leap") and _hop < 0.0 and speed > 8.5 and randf() < dt * float(k.leap): _hop = 0.0; _hop_len = randf_range(0.55, 0.82)
			_calm = _calm + dt if d > float(k.get("calm", 58.0)) or lion.hunt.state >= Hunt.FINISH and d > 24.0 else 0.0
			if _calm > 3.0: state = ALERT; aware = 0.75; _timer = 2.0
		CHARGE:
			var aim := Vector2(lion.position.x, lion.position.z) + Vector2(lion.velocity.x, lion.velocity.z) * clampf(d / 14.0, 0.0, 0.6); want = (aim - p2()).normalized(); goal = 9.6; rig.look_at_point = lion.position
			var hit := position + Vector3(fwd().x, 0, fwd().y) * 1.35
			if speed > 3.0 and Vector2(hit.x, hit.z).distance_to(Vector2(lion.position.x, lion.position.z)) < 0.95 and lion.position.y - position.y < 1.2: lion.knocked(Vector3(fwd().x, 0, fwd().y) * (5.0 + speed * 0.4), 0.16, "horn"); say(); state = FLEE; _calm = 0.0; aware = 1.0
			elif _timer <= 0.0 or d > 45.0: state = ALERT; _timer = 3.0; aware = 0.7
		HELD:
			rig.struggle = lerpf(0.35, 1.0, life); goal = 3.4 * life + 0.35; want = fwd().rotated(sin(Time.get_ticks_msec() * 0.0011 + fit * 40.0) * 0.8)
		DYING:
			var before := rig.fall; var load := minf(load_of(), 1.25); rig.fall = minf(rig.fall + dt / lerpf(1.05, 1.95, load), 1.0); rig.struggle = maxf(0.5 - rig.fall * 1.6, 0.0)
			if before < PreyRig.HIT and rig.fall >= PreyRig.HIT: _thud(load)
			if rig.fall >= 1.0 and air <= 0.0: state = DEAD
			elif rig.fall > 0.8: rig.thrash = clampf(air / air_all, 0.0, 1.0); rig.struggle = 0.30 * rig.thrash
			if air > 0.0:
				_loose = _loose + dt if holders.is_empty() else 0.0
				if _loose > 0.6: if air > air_all * 0.35: rise()
				else: air = 0.0
		DEAD:
			dead_for += dt
			if body: body.step(dt)
			elif herd.cam_dist(position) < 90.0: body = Carcass.new(); add_child(body)
			if carrier == null and rig.lifted > 0.0: rig.lifted = move_toward(rig.lifted, 0.0, dt * 1.6)
	if rig.fall > 0.0 and alive(): rig.fall = maxf(rig.fall - dt / 1.25, 0.0); want = Vector2.ZERO; goal = 0.0      # scrambling back on its feet
	if want.length() > 0.1:
		if _tick % 3 == 0: _steer = herd.steer(self, want)
		want = want.normalized() + _steer
	_move(dt, want, goal)
	_animate(dt)

var _way := Vector2.ZERO; var _tree := Vector2.INF
## From mouthful to mouthful. Returns how fast it walks; _way is where to.
func _feed(_dt: float) -> float:
	_way = Vector2.ZERO
	if _timer <= 0.0:
		if rig.graze > 0.5 or randf() < 0.4:
			rig.graze = 0.0; _timer = randf_range(2.5, 7.0) * float(k.get("walks", 1.0)); _goal = herd.centre + (herd.anchor - herd.centre).limit_length(11.0 * float(k.get("walks", 1.0))) + Vector2.from_angle(randf() * TAU) * randf_range(2.0, herd.spread); say(0.12 if not BULK.has(kind) else 0.02)
			if k.has("browse"):                                  # to the next acacia
				_tree = Vector2.INF; var bd := 26.0
				for o: Vector3 in herd.world.near(_goal): var t := Vector2(o.x, o.y); if absf(o.z - 0.45) < 0.001 and t.distance_to(_goal) < bd: bd = t.distance_to(_goal); _tree = t
				if _tree.is_finite(): _goal = _tree + (p2() - _tree).normalized().rotated(randf_range(-0.7, 0.7)) * 2.4 * scale.x
		else: rig.graze = 1.0; _timer = randf_range(6.0, 18.0)
	if rig.graze < 0.5 and p2().distance_to(_goal) > 1.5: _way = (_goal - p2()).normalized(); return float(k.get("pace", 0.95))
	if _tree.is_finite() and p2().distance_to(_tree) < 5.0: _way = (_tree - p2()).normalized() * 0.01
	return 0.0
func _move(dt: float, want: Vector2, goal: float) -> void:
	var turn := 0.0
	if want.length() > 0.005 and not down():
		var diff := angle_difference(heading, atan2(-want.x, -want.y)); var cap: float = minf(2.4 if goal > 2.0 else 0.9, k.turn / maxf(speed, 0.1)); turn = clampf(diff * 3.0, -cap, cap); goal *= clampf(remap(absf(diff), 0.6, 2.4, 1.0, 0.3), 0.3, 1.0)
	yaw_rate = lerpf(yaw_rate, turn, 1.0 - exp(-6.0 * dt)); heading = wrapf(heading + yaw_rate * dt, -PI, PI)
	speed = move_toward(speed, 0.0 if down() else goal, (k.accel if goal > speed else ((9.0 if rig.rush > 0.6 else 2.0) if rig.fall < PreyRig.HIT else 9.0) if down() else 4.5) * dt); breath = clampf(breath + (-dt / 14.0 * (1.0 + 0.5 * Weather.lean) if speed > 7.0 else dt / 25.0), 0.0, 1.0)
	var p := p2() + fwd() * speed * dt
	if not down() and (speed > 0.05 or _tick % 10 == 0): p = herd.unblock(self, p)
	p = Savanna.keep(p, 4.0)
	var up := 0.0
	if _hop >= 0.0:
		_hop += dt; var q := _hop / _hop_len; up = 4.9 * _hop_len * _hop_len * q * (1.0 - q) * 0.95
		if q >= 1.0 or state >= HELD: _hop = -1.0; up = 0.0
	rig.air = _hop / _hop_len if _hop >= 0.0 else -1.0
	position = Vector3(p.x, herd.world.ground(p.x, p.y) + up, p.y); rotation.y = heading

func _animate(dt: float) -> void:
	_acc += dt; _tick += 1; var cd := herd.cam_dist(position); var every := 1 if cd < 35.0 or state >= HELD and state < DEAD else 2 if cd < 80.0 else 4 if cd < 130.0 else 8
	if carrier or settle > 0.0: every = 1
	elif state == DEAD and dead_for > 1.0: every = 30
	elif cd > 60.0 and speed < 0.05 and state == GRAZE: every *= 2 if cd < 160.0 else 4
	elif not herd.on_screen(position) and cd > 12.0: every = maxi(every, 4 if cd < 45.0 else 8)
	if _tick % maxi(every / herd.lazy, 1): return
	rig.speed = speed; rig.yaw_rate = yaw_rate; rig.update_rig(minf(_acc, 0.15)); _acc = 0.0

# ---------------------------------------------------------------- being caught
func seize(by: Lion) -> void:
	holders.append(by); herd.lazy = 1
	if state == HELD: return
	state = HELD; rig.graze = 0.0; say(); herd.alarm(self, 0.0)
func release(by: Lion) -> void:
	holders.erase(by); rig.haul = 0.0
	if state == HELD and holders.is_empty(): state = FLEE; _calm = 0.0; aware = 1.5; say()
## A place to eat from: the flank, never head or legs.
func table(p: Vector3) -> Vector3: var a := rig.point("chest"); var b := rig.point("pelvis"); return Geometry3D.get_closest_point_to_segment(p, a.lerp(b, 0.15), a.lerp(b, 1.1))
## A spear: it hurts, and it is over with courage.
func speared() -> void:
	life = maxf(life - randf_range(0.25, 0.45), 0.12); herd.lazy = 1; rig.graze = 0.0; if herd.raid: herd.raid.driven(self, null)
## A lion's paw.
func cuffed(by: Lion, harm: float) -> void:
	life -= harm; herd.lazy = 1; get_tree().call_group("dust", "puff", position, 0.7); rig.graze = 0.0; speed *= 0.4
	if life > 0.0: return
	life = 0.0; collapse([-1.0, 1.0].pick_random()); if by == null: return
	by.hunt.kills[kind] = by.hunt.kills.get(kind, 0) + 1; by.hunt.felled.emit(self, true); by.hunt.event.emit("%s down" % kind.capitalize())
## Up again: the bite was not held.
func rise() -> void: state = FLEE; air = 0.0; life = maxf(life, 0.32); throat = false; _calm = 0.0; aware = 1.5; speed = 0.0; _loose = 0.0; herd.lazy = 1; say()
## Off its feet. With seconds to live it lies there kicking until the bite ends it, or gets up if the lion lets go.
func collapse(dir: float, secs := 0.0) -> void: air = secs; air_all = maxf(secs, 0.1); _loose = 0.0; rig.haul = 0.0; state = DYING; rig.fall_dir = dir; rig.rush = clampf(speed / 8.0, 0.0, 1.0); speed = maxf(speed, 1.1); say(0.6)
## The body hits the ground: a dull thump and a ring of dust, bigger for bigger animals.
func _thud(load: float) -> void:
	if herd.cam_dist(position) > 60.0: return
	_hoof.volume_db = lerpf(-5.0, 5.0, load); _hoof.pitch_scale = lerpf(0.50, 0.30, load); _hoof.play()
	var a := rig.point("pelvis"); var b := rig.point("chest")
	for i in 3 + int(load * 4.0): var p := a.lerp(b, randf()) + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)) * rig.size; p.y = herd.world.ground(p.x, p.z); get_tree().call_group("dust", "puff", p, lerpf(0.6, 1.0, load))
