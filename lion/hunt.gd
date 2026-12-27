class_name Hunt
extends Node
## The kill: spring onto the prey, hang on, throat hold, then eat. While active it moves the lion itself.
enum {NONE, HOLD, FINISH, EAT, LIFT, CARRY, DRINK}
const LOAD := {impala = 0.15, hyena = 0.25, warthog = 0.3, wildebeest = 0.75, zebra = 0.8, buffalo = 1.0, elephant = 4.0, giraffe = 2.4, rhino = 3.0, leopard = 0.22, cheetah = 0.2, cattle = 0.95}      # 0 carried in the jaws .. 1 all he can drag
const REACH := 2.1
const SPRING := 5.2       # how far he can pounce
var _cool := 0.0
var lion: Lion
var state := NONE
var prey: Prey
var grip := 0.0
var food := 1.0
var water := 1.0
var share := 1.0           # less while a big male pushes in
var tame := false          # a cub: eats, never hunts
var kills := {}
var prompt := ""
var stealth := ""
var power := 1.0          # weight to hang on with
var _side := 1.0
var _lead := true          # takes the throat; the helper takes the haunch
var _t := 0.0
var _rescue := 0.0
var how := ""              # how he caught it: leap, pounce, run or join
var clean := false         # it went down with the first blow of a leap
var _spot := 1.0           # where he hangs: 0 on the rump .. 1 over the shoulders
var _hook := false         # claws out while he is still in the air
var _heave := 1.0          # seconds since he last threw his weight back
var _clamp := 1.0          # how firmly his jaws are closed
var _muzzle := false       # over the mouth and nose instead of the throat
const MASS := {impala = 50.0, hyena = 60.0, cheetah = 45.0, leopard = 60.0, warthog = 75.0, wildebeest = 210.0, zebra = 270.0, cattle = 320.0, buffalo = 620.0, giraffe = 950.0, rhino = 1600.0, elephant = 4000.0}
var _kick := 0.0
signal event(text: String)
var _mobbed := false             # hyenas all round: no time to take hold of anything
signal felled(m: Prey, lead: bool)      # an animal is dead: lead means that he had it by the throat

func herds() -> Array: return get_tree().get_nodes_in_group("herds")
func _closest(dead: bool, reach: float) -> Prey:
	var best: Prey = null; var bd := reach; var head := lion.global_position + Vector3(-sin(lion.heading), 0, -cos(lion.heading)) * 0.7 + Vector3.UP * 0.8
	for h in herds():
		if h.asleep: continue
		for m: Prey in h.members:
			if absf(m.position.y - lion.position.y) > 1.9 or m.down() != dead or dead and (m.state != Prey.DEAD or m.meat <= 0.0 or m.carrier != null) or m.position.distance_squared_to(lion.position) > 64.0: continue
			var q := m.nearest(head); var d := Vector2(q.x - head.x, q.z - head.z).length()
			if (m == lion.lock or m == lion.quarry) and d < reach: d *= 0.4
			if d < bd: bd = d; best = m
	return best
## Two lions on one animal take opposite sides.
func _partner() -> bool: return prey.holders.size() > 1
## Keeps the lion from walking through the animals.
func push_out() -> void:
	for o: Lion in get_tree().get_nodes_in_group("lions"):
		if o == lion or o == lion.cuddle or o.cuddle == lion or absf(o.position.y - lion.position.y) > 0.9: continue
		for a in [0.4, -0.45]:
			for b in [0.4, -0.45]:
				var v: Vector3 = lion.global_position + lion.global_basis.z * float(a) - o.global_position - o.global_basis.z * float(b); var d := Vector2(v.x, v.z); var l := d.length()
				if l < 0.52 and l > 0.001: d = d / l * (0.52 - l) * 0.3; lion.global_position += Vector3(d.x, 0, d.y)
	for h in herds():
		if h.asleep: continue
		for m: Prey in h.members:
			if m == prey and state != NONE or m.position.distance_squared_to(lion.position) > 25.0: continue
			for z in [0.35, -0.45]:
				var c: Vector3 = lion.global_position + lion.global_basis.z * float(z); var q := m.nearest(c + Vector3.UP * 0.4)
				if lion.global_position.y - m.position.y > (0.6 if m.down() else 1.3): continue
				var d := Vector2(c.x - q.x, c.z - q.z); var r := 0.24 + m.girth() * 0.85; var l := d.length()
				if l < r and l > 0.001: d = d / l * (r - l) * 0.5; lion.global_position += Vector3(d.x, 0, d.y); if lion.speed > 3.0: lion.speed *= 0.94

func _read_stealth() -> void:
	stealth = ""; var best := 0.0; var near := false
	for h in herds():
		if h.kind == "hyena" or h is Giants or h.asleep: continue
		for m: Prey in h.members:
			if m.alive() and m.position.distance_squared_to(lion.position) < 3600.0: near = true; best = maxf(best, 2.0 if m.state >= Prey.FLEE else m.aware)
	for c: Camp in get_tree().get_nodes_in_group("camp"): if c.watches(): near = true; best = maxf(best, c.sees())
	if near: stealth = "Hidden" if best < 0.15 else "They sense something" if best < 0.35 else "Being watched" if best < 1.0 else "Spotted"

## Returns true while the hunt is in control of the lion.
func step(dt: float, attack: bool, holding: bool, take := false) -> bool:
	prompt = ""; _t += dt; _cool -= dt
	lion.rig.grab = move_toward(lion.rig.grab, 1.0 if state == HOLD or _riding() else 0.0, dt * (5.0 if state == HOLD else 7.0 if _riding() else 2.6))
	lion.rig.feed = move_toward(lion.rig.feed, 1.0 if (state == FINISH or state == EAT or state == DRINK) and _t > 0.35 else 0.0, dt * 2.2); lion.rig.chewing = state == EAT or state == DRINK
	if not tame and Engine.get_physics_frames() % 10 == 0: _read_stealth()
	match state:
		NONE:
			if tame:
				if holding: var k := _closest(true, 2.5); if k: prey = k; state = EAT; _t = 0.0; return true
				if holding and water < 0.98 and _shore(): state = DRINK; _t = 0.0; lion.speed = 0.0; return true
				return false
			if lion._stagger > 0.0: return false
			if Engine.get_physics_frames() % 10 == 0: _mobbed = lion.cam != null and Clan.mobbing(lion) != null
			if _mobbed: return false
			if not lion.springing: _hook = false
			elif attack: _hook = true
			var m := _closest(false, REACH)
			if m and m.state != Prey.CHARGE:
				prompt = "E   join in" if m.state == Prey.HELD else "E   pounce"
				if attack or lion.springing and lion.velocity.y < (1.5 if lion.leapt else 4.5): _seize(m); return true
				return false
			if lion.springing and lion.leapt and lion.quarry != null: prompt = "" if _hook else "E   claws out"; return false
			var c := _closest(true, 2.5)
			if c and lion.speed < 4.5:
				var w := c.load_of()
				if take and w <= 1.3: _take(c); return true
				prompt = "" if c.stored or w > 1.3 else "G   carry, light" if w < 0.4 else "G   drag, heavy" if w < 0.9 else "G   drag, very heavy"
				if food >= 0.97: prompt = "Full     " + prompt
				else:
					prompt = (prompt + "     Hold E   eat").strip_edges()
					if holding: prey = c; state = EAT; _t = 0.0; return true
				return false
			if water < 0.96 and lion.speed < 2.0 and lion.is_on_floor() and _shore():
				prompt = "Hold E   drink"; if holding: state = DRINK; _t = 0.0; lion.speed = 0.0; return true
				return false
			var far := _closest(false, SPRING)
			if far and far.state != Prey.CHARGE and lion.is_on_floor():
				var v := (far.p2() - Vector2(lion.position.x, lion.position.z)).normalized()
				if v.dot(Vector2(-sin(lion.heading), -cos(lion.heading))) > 0.6:
					prompt = "E   pounce" + ("     Space   leap" if lion.speed > 5.0 else "")
					if attack and _cool <= 0.0: _cool = 0.8; lion.lunge(far)
			if prompt == "" and lion.cam != null and lion.speed > 5.0 and lion.is_on_floor() and mark() != null: prompt = "Space   leap on it"
			return false
		HOLD: _hold(dt, attack, holding)
		FINISH:
			_finish(dt, holding); if state == NONE: prey = null
		EAT:
			_stand_at(prey.table(lion.global_position), 1.04 * lion.size + prey.girth() * 0.85, dt); if _t > 1.0 and prey.body: prey.body.open_at(lion.rig.jaw_position())
			lion.rig.lie = move_toward(lion.rig.lie, 0.0, dt); lion.rig.stalk = move_toward(lion.rig.stalk, 0.75, dt * 2.0); prompt = "Eating"
			if Engine.get_physics_frames() % 60 == 0 and randf() < 0.18: lion.growl("growl", -4.0)
			if _t > 1.0: var bite := minf(dt * 0.07 * lion.size * share, prey.meat); food = minf(food + bite / lion.size, 1.0); prey.meat -= bite
			if prey.carrier != null: state = NONE
			elif not holding or prey.meat <= 0.0 or food >= 1.0: state = NONE; if food >= 1.0: event.emit("Full")
		DRINK:
			lion.speed = 0.0; lion.rig.stalk = move_toward(lion.rig.stalk, 0.8, dt * 2.0); lion.rig.look_dir = (-lion.global_basis.z + Vector3.DOWN * 0.5).normalized(); prompt = "Drinking"
			if _t > 0.9: water = minf(water + dt / 7.0, 1.0); lion.rig.gore = maxf(lion.rig.gore - dt * 0.12, 0.0)
			if not holding or water >= 1.0: state = NONE
		LIFT: _lift(dt); if take and _t > 0.3: let_go()
		CARRY:
			if not is_instance_valid(prey): prey = null; state = NONE
			elif prey.meat <= 0.0 or take: put_down()
			else: prompt = "G   leave it in the den" if Savanna.in_den(prey.position.x, prey.position.z) else "G   put down"
			if state == CARRY and lion.winded and heft() > 0.4: prompt = "Catching his breath     " + prompt
	lion.rig.carry = move_toward(lion.rig.carry, 1.0 if state == CARRY else 0.0, dt * 3.0)
	return state != NONE and state != CARRY      # while carrying he walks by himself, only slower

func _shore() -> bool:
	var a := lion.global_position - lion.global_basis.z * 1.15; var q := Savanna.pool_at(Vector2(a.x, a.z)); if Vector2(a.x, a.z).distance_to(Vector2(q.x, q.y)) > 24.0 * q.w: return false
	return herds()[0].world.ground(a.x, a.z) - q.z < -1.36
# ---------------------------------------------------------------- taking the kill home
func heft() -> float: return prey.load_of() * lerpf(0.55, 1.0, prey.meat / float(prey.k.meat)) * (1.0 - 0.12 * float(lion.rig.genes.build))
func _take(c: Prey) -> void:
	prey = c; c.carrier = lion; c.settle = 0.0; state = LIFT; _t = 0.0; lion.lock = null; lion._hush()
	_arc = INF; _side = -c.rig.fall_dir      # the legs point away from him
	lion.rig.carry_side = _side; lion.rig.carry_load = heft(); _bite = 0.0; _wag = 0.0
## Walk round to the back of the neck, then bite. Never across the body.
func _lift(dt: float) -> void:
	var m := prey; var b := Basis(Vector3.UP, m.heading); var n := m.rig.point("neck2"); var here := lion.global_position - n; here.y = 0.0
	var l := b.inverse() * here; if _arc == INF: _arc = atan2(l.x, -l.z)
	var a := _arc; var goal := -_side * 1.75      # 0 ahead of the nose, +-PI over the body
	a = move_toward(a, goal, dt * 2.6); _arc = a; var r := move_toward(l.length(), 1.0, dt * 1.6)
	var at := n + b * Vector3(sin(a), 0, -cos(a)) * r; at.y = m.herd.world.ground(at.x, at.z); var near := smoothstep(0.7, 0.1, absf(a - goal))
	_glide(at, lerp_angle(atan2(here.x, here.z), m.heading + _side * -0.35, near * 0.7), dt, 9.0, 0.0); lion.rig.look_dir = (n - lion.rig.head_position()).normalized()
	lion.rig.stalk = move_toward(lion.rig.stalk, 0.45 * near, dt * 2.0)
	if absf(a - goal) < 0.12 and r < 1.1 and here.length() < 1.35 and near > 0.9 or _t > 3.5: state = CARRY; _t = 0.0; lion.speed = 0.0; _wag = angle_difference(lion.heading, m.heading); _from = m.position; lion.growl("growl", -6.0)
var _arc := INF; var _bite := 0.0; var _wag := 0.0; var _from := Vector3.ZERO; var _drag: AudioStreamPlayer3D
## The body hangs from the jaws beside him and swings out behind in the turns. Called after the lion has moved.
func tow(dt: float) -> void:
	var m := prey; var s := m.scale.x; var rig := m.rig; _bite = minf(_bite + dt * 1.6, 1.0); var e := smoothstep(0.0, 1.0, _bite); var ld := heft()
	lion.rig.carry_load = ld; lion.rig.carry_side = _side
	var jaw := lion.rig.jaw_position(); var v := lion.speed / (1.1 * rig.size * s)
	# towing: the body lines up behind the bite as he moves, kept off his flank
	_wag -= lion.yaw_rate * dt; _wag = lerpf(_wag, 0.0, 1.0 - exp(-(0.5 + v * 1.3) * dt)); _wag = clampf(_wag * _side, -1.05, 0.06) * _side
	var hd := lion.heading + _wag; var b := Basis(Vector3.UP, hd); var neck := rig.pos[rig.id.neck1] * s; var reach := rig.rest[rig.id.neck1].distance_to(rig.rest[rig.id.neck2]) * s
	var lb := Basis(Vector3.UP, lion.heading); var jl := (jaw - lion.global_position) * lb      # jaw as seen by the lion
	var high := jaw.y - (m.position.y + neck.y); rig.lifted = clampf(rig.lifted + (high - reach * 0.7) * dt * 7.0 * e, 0.0, lerpf(0.55, 0.10, ld))      # the shoulders come up as far as he can lift them
	var up := clampf(high, -reach * 0.8, reach * 0.8); var flat := sqrt(reach * reach - up * up)
	var out := clampf(0.27 + rig.half_width * s * 0.9 - absf(jl.x), 0.0, flat * 0.9)
	var at := jaw + b * Vector3(_side * out, 0, sqrt(flat * flat - out * out)); at -= b * Vector3(neck.x, 0, neck.z)
	# trunks and boulders push the trailing end aside
	var mid := Vector2(at.x, at.z) + Vector2(b.z.x, b.z.z) * 0.35 * rig.size; var free := m.herd.unblock(null, mid)
	if free != mid: var j2 := Vector2(jaw.x, jaw.z); _wag -= clampf((mid - j2).angle_to(free - j2), -0.1, 0.1)
	at.y = 0.0; var p := _from.lerp(at, e); m.heading = lerp_angle(m.heading, hd, 1.0 - exp(-lerpf(3.0, 22.0, e) * dt)); m.position = Vector3(p.x, m.herd.world.ground(p.x, p.z), p.z); m.rotation.y = m.heading
	rig.bite = rig.point("neck2").lerp(jaw, e)
	if _drag == null: _drag = AudioStreamPlayer3D.new(); var w: AudioStreamWAV = preload("res://audio/drag.wav"); w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = int(w.get_length() * w.mix_rate); _drag.stream = w; _drag.unit_size = 4.0; lion.add_child(_drag); _drag.play()
	_drag.volume_db = linear_to_db(clampf(lion.speed / 2.0, 0.0, 1.0) * lerpf(0.12, 0.7, ld) + 0.0001)
	if ld > 0.4 and lion.speed > 0.6 and Engine.get_physics_frames() % 22 == 0: get_tree().call_group("dust", "puff", rig.point("pelvis") - Vector3.UP * 0.2, 0.6)
func put_down() -> void:
	var m := prey; let_go()
	if m.meat > 0.0 and Savanna.in_den(m.position.x, m.position.z): m.stored = true; event.emit("Safe in the den")
	elif m.meat > 0.0: m.stored = false

## The animal he would come down on if he leapt now.
func mark() -> Prey:
	if tame or _mobbed: return null
	var f := Vector2(-sin(lion.heading), -cos(lion.heading)); var here := Vector2(lion.position.x, lion.position.z)
	var fits := func(m: Prey, wide: float) -> bool: var v := m.p2() - here; var d := v.length(); return m.alive() and m.state != Prey.CHARGE and d > 1.2 and d < 9.0 and f.dot(v / d) > wide and (m.young or float(MASS[m.kind]) < 1200.0)
	if lion.lock != null and is_instance_valid(lion.lock) and fits.call(lion.lock, 0.45): return lion.lock
	var m := _closest(false, 7.6); return m if m and fits.call(m, 0.75) else null
func _share(m: Prey) -> float:
	var mine := 190.0 * (1.0 if lion.male else 0.85) * pow(lion.size, 2.4) * sqrt(clampf(power, 0.2, 1.5)); var its := float(MASS[m.kind]) * (pow(m.scale.x, 3.0) if m.young else 1.0); return mine / (mine + its)
## The first contact. What counts is his weight against its own, and how he comes: from the side and out of the air he bowls it over,
## from behind he hooks the rump and has to drag it down, and from the front he meets the horns.
func _seize(m: Prey) -> void:
	lion._hush(); lion.growl("snarl", 2.0); prey = m; if lion.lock: lion.lock = m      # whichever he actually caught is now the one that matters
	how = "join" if m.state == Prey.HELD else "leap" if lion.springing and lion.leapt else "pounce" if lion.springing else "run"
	state = HOLD; _t = 0.0; _rescue = 0.0; _kick = randf_range(1.2, 2.4); lion.springing = false; lion.leapt = false; _heave = 1.0; clean = false
	var to := lion.global_position - m.position; to.y = 0.0; var r := Vector3(cos(m.heading), 0, -sin(m.heading)); var f := Vector3(-sin(m.heading), 0, -cos(m.heading)); _side = 1.0 if to.dot(r) >= 0.0 else -1.0
	var front := clampf(to.normalized().dot(f), -1.0, 1.0); var across := lion.speed * absf(sin(angle_difference(lion.heading, m.heading))); var unseen := m.state < Prey.FLEE and m.aware < 1.0
	if m.kind == "buffalo" and not m.young and front > 0.75 and not unseen and lion.cam != null and m.holders.is_empty() and randf() < 0.5:      # horns first is a bad idea
		state = NONE; prey = null; lion.knocked(f * (5.0 + m.speed * 0.4), 0.12, "horn"); m.say(); m.spook(); event.emit("Thrown by the horns"); return
	_spot = clampf((to.dot(f) + 0.75 * m.rig.size) / (1.1 * m.rig.size), 0.0, 1.0); if m.rig.back_height * m.scale.x > 1.75: _spot = 0.0
	lion.rig.grab_lift = clampf((m.rig.back_height * (m.scale.x if m.young else 1.0) - 1.25) / 0.27, -1.2, 1.0); grip = clampf(0.72 + 0.10 * float(lion.rig.genes.build) - maxf(front, 0.0) * 0.35 + lion.speed * 0.012 + (0.10 if _hook else 0.0) + randf_range(-0.10, 0.06), 0.25, 0.95)
	if not m.holders.is_empty(): _side = -m.holders[0].hunt._side; grip = maxf(grip, 0.7)
	var blow := _share(m) * (0.34 + 0.055 * across + 0.02 * m.speed + (0.34 if how == "leap" else 0.18 if how == "pounce" else 0.0) + (0.12 if _hook else 0.0) + (0.22 if unseen else 0.0)) * (1.0 - 0.5 * maxf(front, 0.0)) + randf_range(-0.05, 0.05); _hook = false
	m.seize(lion); m._thud(clampf(blow * 1.3, 0.1, 0.8)); if lion.cam: lion.cam.kick = clampf(blow * 1.6, 0.2, 1.0)
	if blow > 0.42 * lerpf(0.55, 1.0, m.life):
		clean = how == "leap"; _aim_paws(m); _fell(m, true); if how == "run" and m.load_of() < 0.4: lion.rig.speed = lion.speed; lion.rig.swipe()      # a small one running for its life only has to be tripped
	else: m.life = maxf(m.life - maxf(blow, 0.0) * 0.5, minf(m.life, 0.12))
## Down it goes, and he goes for the throat.
func _fell(m: Prey, hard: bool) -> void:
	var v := m.speed; m.life = 0.0; m.collapse(-_side, lerpf(2.2, 7.5, smoothstep(0.1, 1.05, m.load_of()))); if hard: m.speed = v; m.rig.rush = clampf(maxf(v, 5.0) / 8.0, 0.0, 1.0)
	m.holders.erase(lion); m.holders.push_front(lion); _lead = true; state = FINISH; _t = 0.0; _clamp = 1.0; _muzzle = m.load_of() >= 0.7 and randf() < 0.4; lion.speed = 0.0 if not hard else minf(v, 6.0)
func lead() -> bool: return _lead
## Still on its back while it goes over.
func _riding() -> bool: return state == FINISH and _lead and _t < 0.4 and how != "run" and prey != null and prey.load_of() >= 0.4
## The bite that kills: throat or muzzle, held until it has no breath left. A big animal gets up again if he lets go too soon.
func _finish(dt: float, holding: bool) -> void:
	var m := prey
	if not is_instance_valid(m) or m.alive(): state = NONE; event.emit("It got up again"); return
	if not m.holders.is_empty(): _lead = m.holders[0] == lion
	if m.speed > 0.4: var s := m.fwd() * m.speed * dt; lion.global_position += Vector3(s.x, 0, s.y)
	if _riding(): _aim_paws(m)
	if _lead: _stand_at(m.rig.point("head") if _muzzle else m.rig.point("neck2"), 1.12, dt)
	else: _stand_at(m.rig.point("pelvis"), 1.12 + m.girth() * 0.85, dt)
	lion.rig.stalk = move_toward(lion.rig.stalk, 0.6, dt * 2.0)
	if _lead and m.air > 0.0 and m.rig.fall > 0.7 and _t > 0.7:
		var firm := holding or lion.cam == null or not lion.auto.is_empty() and lion.auto.has("firm"); m.throat = true
		_clamp = move_toward(_clamp, 1.0 if firm else 0.0, dt * (3.0 if firm else 0.25)); m.air -= dt * lerpf(0.30, 1.0, _clamp) * (1.0 + 0.25 * (m.holders.size() - 1))
		if _clamp <= 0.0 and m.load_of() >= 0.6 and m.air > m.air_all * 0.35: m.holders.erase(lion); if m.holders.is_empty(): m.rise(); state = NONE; lion._stagger = 0.35; event.emit("It got up again"); return
	grip = 1.0 - clampf(m.air / m.air_all, 0.0, 1.0); prompt = "" if not _lead else "Hold E   " + ("bite the neck" if m.load_of() < 0.4 else "close its muzzle" if _muzzle else "bite the throat")
	if _t > 1.0 and m.air <= 0.0 and m.rig.fall >= 1.0:
		state = NONE; m.throat = true; felled.emit(m, _lead); if _lead: kills[m.kind] = kills.get(m.kind, 0) + 1; event.emit("%s down" % (m.kind.capitalize() if m.kind != "cattle" else "Cow"))

func _hold(dt: float, attack: bool, holding: bool) -> void:
	var m := prey
	if Engine.get_physics_frames() % 60 == 0 and randf() < 0.55: lion.growl("snarl", -2.0)
	if m.down(): state = FINISH; _t = 0.0; _lead = not m.holders.is_empty() and m.holders[0] == lion; _muzzle = false; clean = false; lion.speed = 0.0; return
	var tired := lerpf(0.65, 1.0, m.breath)
	if attack: grip = minf(grip + 0.10, 1.0)
	elif holding: grip = minf(grip + 0.10 * dt, 1.0)      # just holding on is enough for a wildebeest, not for a buffalo
	# weight tells: a buffalo empties him in about ten seconds, an impala hardly at all, and tired forelegs slip
	lion.stamina = maxf(lion.stamina - lerpf(0.01, 0.10, minf(m.load_of(), 1.3)) * lerpf(0.5, 1.0, m.life) * (0.5 if _partner() else 1.0) * dt, 0.0)
	grip -= lerpf(1.3, 1.0, smoothstep(0.0, 0.25, lion.stamina)) * float(m.k.drain) * lerpf(0.55, 1.0, m.life) * tired * dt / power * (0.4 if _partner() else 1.0); m.life -= dt / float(m.k.hold) * lerpf(0.6, 1.0, grip)
	prompt = ("Tap E   hang on" if m.load_of() >= 1.0 else "Hold or tap E   hang on") + ("     Space   drag it down" if _heave > 0.75 and lion.stamina > 0.03 else "")
	_kick -= dt
	if _kick <= 0.0:
		_kick = randf_range(1.6, 3.0)
		if m.kind == "giraffe" and not m.young and randf() < (0.10 if _partner() else 0.42):      # one kick can break a jaw
			var bk := Basis(Vector3.UP, m.heading); m.release(lion); state = NONE; prey = null; lion.knocked(bk * Vector3(_side * 3.4, 0, 3.0), 0.18, "hoof"); event.emit("Kicked off"); return
		if m.kind == "zebra" and _spot < 0.4 and lion.cam != null and not _partner() and randf() < 0.13:      # straight behind a zebra is where the hooves are
			var bz := Basis(Vector3.UP, m.heading); m.release(lion); state = NONE; prey = null; lion.knocked(bz * Vector3(_side * 2.2, 0, 3.0), 0.08, "hoof"); event.emit("Kicked off"); return
		if m.kind == "leopard" and randf() < 0.5: lion.hurt.emit(0.04); Scars.blow(lion, "lion", 0.04, Vector3(0, 0, -1)); m.say()
	if m.kind == "buffalo" and m.life < 0.55 and _rescue == 0.0: _rescue = 1.0; if randf() < 0.8: m.herd.rescue(m)
	# he throws his weight back and pulls
	_heave += dt; if _heave > 0.75 and lion.stamina > 0.03 and lion._just("jump"): _heave = 0.0; lion.stamina = maxf(lion.stamina - 0.03 - 0.06 * minf(m.load_of(), 1.3), 0.0); grip -= 0.07 * minf(m.load_of(), 1.3); m.life -= 0.29 * _share(m) * lerpf(0.6, 1.0, grip); m.say(0.4); if lion.cam: lion.cam.kick = maxf(lion.cam.kick, 0.25)
	if m.rig.back_height * m.scale.x <= 1.75 and m.life < 0.6: _spot = move_toward(_spot, 1.0, dt * 0.6)      # its legs give: he works his way up to the neck
	m.rig.haul_side = _side; m.rig.haul = clampf(lerpf(0.35 + 0.65 * (1.0 - m.life), 0.25 * (1.0 - m.life), _spot) + 0.55 * sin(PI * clampf(_heave / 0.6, 0.0, 1.0)), 0.0, 1.2)
	# hind feet on the ground: beside the flank with the forepaws over the back, or behind with the claws in the rump
	var b := Basis(Vector3.UP, m.heading); var s := m.scale.x; var hw := m.rig.half_width * s; var tug := 0.14 * sin(PI * clampf(_heave / 0.6, 0.0, 1.0))
	var over := Vector3(hw + (0.50 if m.load_of() >= 1.0 else 0.40), 0, 0.42 * s * lerpf(1.0, m.rig.size, 0.6)); var rear := Vector3(hw * 0.6 + 0.22, 0, m.rig.rest[m.rig.id.pelvis].z * s + 0.80); var w := over.lerp(rear, 1.0 - _spot)
	var at := m.position + b * Vector3(_side * (w.x + tug), 0, w.z + tug); at.y = m.herd.world.ground(at.x, at.z); _glide(at, m.heading + _side * lerpf(0.32, 0.80, _spot), dt, 13.0, m.speed)
	_aim_paws(m)
	if m.life <= 0.0: _fell(m, false)
	elif grip <= 0.0: m.release(lion); state = NONE; prey = null; lion.knocked(b * Vector3(_side * 2.6, 0, 1.6)); event.emit("Shaken off")
## Forepaws and eyes: over the back, or on the rump.
func _aim_paws(m: Prey) -> void:
	var b := Basis(Vector3.UP, m.heading); var s := m.scale.x; var hw := m.rig.half_width * s; var id := m.rig.id; var hz: float = m.rig.rest[id.pelvis].z
	var top := m.rig.point("chest"); var bh := m.rig.back_height * s; var tall := bh > 1.75; bh = minf(bh, 1.6); var up := m.position.y + bh + m.rig.pos[id.spine2].y * s - m.rig.rest[id.spine2].y * s; if tall: top.y = minf(top.y, m.position.y + 1.9)
	var low := minf(m.rig.point("pelvis").y + (m.rig.back_height - m.rig.rest[id.pelvis].y) * s - 0.05, m.position.y + 1.62)
	var paw := func(x: float, y: float, z: float, h: float) -> Vector3: var q := m.position + b * Vector3(_side * x * hw, 0, z * s); q.y = h + y; return q
	var near: Vector3 = paw.call(0.80, -0.26, -0.28, up); var far: Vector3 = paw.call(0.05, 0.0, 0.02, up) if not tall else paw.call(0.95, 0.0, 0.30, up)      # too tall to reach over: both paws on the flank
	near = near.lerp(paw.call(0.95, -0.22, hz - 0.02, low), 1.0 - _spot); far = far.lerp(paw.call(-0.25 if not tall else 0.5, -0.04, hz + 0.06, low), 1.0 - _spot)
	lion.rig.grab_r = near if _side < 0.0 else far; lion.rig.grab_l = far if _side < 0.0 else near
	var bite := (top + b * Vector3(0, 0.12, -0.30)).lerp(paw.call(0.3, 0.05, hz - 0.12, low), 1.0 - _spot); lion.rig.look_dir = (bite - lion.rig.head_position()).normalized()
func let_go() -> void:
	if state == HOLD: prey.release(lion)
	elif state == FINISH and is_instance_valid(prey) and prey.air > 0.0: prey.holders.erase(lion)
	if state >= LIFT and is_instance_valid(prey): prey.carrier = null; prey.settle = 2.0; prey.rig.bite = Vector3.INF
	if _drag: _drag.queue_free(); _drag = null
	state = NONE; prey = null

func _stand_at(p: Vector3, off: float, dt: float) -> void:
	var d := lion.global_position - p; d.y = 0; d = d.normalized() if d.length() > 0.05 else lion.global_basis.z
	var at := p + d * off; at.y = prey.herd.world.ground(at.x, at.z); _glide(at, atan2(d.x, d.z), dt, 3.5, 0.0); lion.rig.look_dir = (p - lion.rig.head_position()).normalized()
func _glide(at: Vector3, yaw: float, dt: float, stiff: float, carry: float) -> void:
	var before := lion.global_position; lion.global_position = before.lerp(at, 1.0 - exp(-stiff * dt)); lion.global_position.y = maxf(lion.global_position.y, at.y) if stiff > 5.0 and _t < 0.2 else lerpf(lion.global_position.y, at.y, 1.0 - exp(-14.0 * dt))
	var dy := angle_difference(lion.heading, yaw) * (1.0 - exp(-stiff * 0.8 * dt)); lion.heading = wrapf(lion.heading + dy, -PI, PI); lion.rotation.y = lion.heading; lion.yaw_rate = dy / dt * 0.5
	lion.speed = move_toward(lion.speed, maxf(carry, minf((lion.global_position - before).length() / dt, 2.0) if stiff < 5.0 else carry), 14.0 * dt); lion.velocity = Vector3.ZERO
