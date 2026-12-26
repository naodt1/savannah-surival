class_name Herd
extends Node3D
## Keeps one species together: shared flow, alarm that spreads, obstacle avoidance, slow replacement of losses.
var kind := "wildebeest"
var count := 12
var home := Vector2.ZERO
var spread := 13.0
var world: Savanna
var lion: Lion                 # the player
var lions: Array[Lion] = []    # everyone to be afraid of
var members: Array[Prey] = []
var centre := Vector2.ZERO
var flow := Vector2.ZERO
var anchor := Vector2.ZERO     # where they are slowly grazing towards
var _respawn := 0.0
var fright: Prey               # a leopard or cheetah among them
var room := 1.0                # big animals keep further apart
## Which members are born small, by their place in the herd.
func young_at(i: int) -> bool: return count > 1 and (kind == "elephant" and i % 3 == 2 or kind == "giraffe" and i % 4 == 3 or kind == "rhino" and i == 1)
## Far from every lion a herd sleeps: nobody is drawn or thinks, the whole group just drifts towards its next pasture.
var asleep := false
var raid: Raid                  # they are after people
var _nap := 0.0
static var eye: Node3D          # while a film is shown, its camera keeps the animals around it awake
func wake() -> void:
	if not asleep: return
	asleep = false; for m in members: m.visible = true; m.rig.reset_pose(); m.settle = 0.5; if m.alive(): m.state = Prey.GRAZE; m.aware = 0.0; m.speed = 0.0
func _doze(dt: float) -> bool:
	if Engine.get_physics_frames() % 30 == get_index() % 30 or _nap < 0.0:
		var d := INF; for l in _wakers(): d = minf(d, Vector2(l.position.x, l.position.z).distance_to(centre))
		if eye: d = minf(d, Vector2(eye.global_position.x, eye.global_position.z).distance_to(centre))
		var far := d > (330.0 if asleep else 370.0) and not members.any(func(m: Prey) -> bool: return m.state == Prey.HELD or m.carrier != null or m.state == Prey.DYING)
		if far != asleep:
			asleep = far
			for m in members:
				m.visible = not far
				if not far: m.rig.reset_pose(); m.settle = 0.5; if m.alive(): m.state = Prey.GRAZE; m.aware = 0.0; m.speed = 0.0
	if not asleep: return false
	_nap += dt
	if _nap > 2.0:
		_stay -= _nap; if _stay < 0.0: _move_on()
		var step := (anchor - centre).limit_length(0.5 * _nap); centre += step
		for m in members:
			if m.alive(): var p := unblock(null, m.p2() + step); m.position = Vector3(p.x, world.ground(p.x, p.y), p.y)
			else: m.dead_for += _nap
		_starve(_nap)
		if alive() < count: _respawn += _nap / (1.0 + 4.0 * Weather.lean); if _respawn > 75.0: _respawn = 0.0; _spawn(centre + Vector2.from_angle(randf() * TAU) * spread * 0.6); members[-1].visible = false
		_nap = 0.0
	return true
func _wakers() -> Array[Lion]: return lions
var _stay := randf_range(40.0, 120.0)
var _alarms: Array = []
func _ready() -> void:
	add_to_group("herds"); centre = home; anchor = home; room = {elephant = 2.3, rhino = 1.9, giraffe = 1.7}.get(kind, 1.0)
	for i in 40: if Savanna.pool_dist(home) < 24.0 + spread: home += Vector2.from_angle(i * 0.9) * (4.0 + i)
	centre = home; anchor = home
	home = Savanna.keep(home, 90.0); centre = home; anchor = home
	for i in count: _spawn(home + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * spread)
func _spawn(at: Vector2) -> void:
	var p := _make(); p.kind = kind; p.herd = self; at = unblock(null, at); p.position = Vector3(at.x, world.ground(at.x, at.y), at.y); add_child(p); members.append(p)
func _make() -> Prey: return Prey.new()
func _move_on() -> void:
	_stay = randf_range(70.0, 180.0)
	var base := home + near_water(home); var wide := lerpf(90.0, 170.0, Weather.green)
	for i in 12:
		anchor = centre + (base + Vector2.from_angle(randf() * TAU) * randf_range(10.0, wide) - centre).limit_length(92.0)
		if Savanna.pool_dist(anchor) > 22.0 and Savanna.inside(anchor, 90.0): break
## In the rains there is water and grass everywhere and the herds spread out. The drier it gets, the closer they stay to what is left.
func near_water(from: Vector2) -> Vector2:
	var pull := clampf(0.34 * (1.0 - Weather.green) + 0.55 * Weather.parch, 0.0, 0.85) * (0.45 if kind in ["giraffe", "impala"] else 0.0 if kind in ["hyena", "leopard", "cheetah", "cattle"] else 1.0); if pull < 0.02: return Vector2.ZERO
	var w := Savanna.pool_at(from); var m := Vector2(w.x, w.y); return ((m + (from - m).normalized() * (28.0 * w.w + 12.0) - from) * pull).limit_length(280.0 + 260.0 * Weather.parch)
## In a long drought the weakest die, a few here and there, where nobody is looking. What is left feeds whoever finds it.
var _hungry := randf_range(0.0, 500.0)
func _starve(dt: float) -> void:
	if Weather.lean < 0.3 or not kind in ["wildebeest", "zebra", "buffalo", "impala", "warthog"]: return
	_hungry += dt * Weather.lean; if _hungry < 700.0 or alive() < count * 0.55: return
	var weak: Prey = null; for m in members: if m.state == Prey.GRAZE and m.carrier == null and (weak == null or m.fit < weak.fit): weak = m
	if weak == null or cam_dist(weak.position) < 70.0 or cam_dist(weak.position) < 160.0 and on_screen(weak.position): return
	_hungry = randf_range(0.0, 300.0); weak.state = Prey.DEAD; weak.life = 0.0; weak.dead_for = 5.0; weak.speed = 0.0; weak.meat *= 0.6; weak.rig.graze = 0.0; weak.rig.fall_dir = 1.0 if randf() < 0.5 else -1.0; weak.rig.fall = 1.0; weak.rig.reset_pose(); weak.rig.update_rig(0.016)
func cam_dist(p: Vector3) -> float: var c := get_viewport().get_camera_3d(); return c.global_position.distance_to(p) if c else 0.0
func on_screen(p: Vector3) -> bool: var c := get_viewport().get_camera_3d(); return c == null or c.global_basis.z.dot(p - c.global_position) < 0.0 and c.is_position_in_frustum(p + Vector3.UP)
func alive() -> int: return members.reduce(func(n: int, m: Prey) -> int: return n + int(m.alive()), 0)
## A saved game is put back, or months go by: nothing from before still counts.
func forget() -> void: fright = null; raid = null; lazy = 1; _owed = 0.0
## A calm herd far off takes its steps less often: every second, fourth or sixth time, each as long as it needs to be.
var lazy := 1; var _beat := randi() % 12; var _owed := 0.0
func _relax() -> void:
	lazy = 1; var d := cam_dist(Vector3(centre.x, world.ground(centre.x, centre.y), centre.y)); if d < 75.0: return
	for m in members: if m.state != Prey.GRAZE and m.state != Prey.DEAD or m.speed > 2.4 or m.carrier != null or m.settle > 0.0: return
	lazy = 2 if d < 130.0 else 4 if d < 200.0 else 6
func _physics_process(dt: float) -> void:
	if _doze(dt): return
	_beat += 1; _owed += dt
	if _beat % 12 == 0: _relax()
	if _beat % lazy: return
	dt = _owed; _owed = 0.0
	var c := Vector2.ZERO; var f := Vector2.ZERO; var n := 0; var nf := 0
	for m in members:
		if m.alive() and m.state != Prey.HELD:
			c += m.p2(); n += 1
			if m.state == Prey.FLEE: f += m.fwd(); nf += 1
	if n: centre = c / n
	flow = f / nf if nf else Vector2.ZERO
	_starve(dt); _stay -= dt
	if _stay < 0.0 or nf: _move_on(); if nf: anchor = centre
	for a in _alarms: a[1] -= dt; if a[1] <= 0.0 and is_instance_valid(a[0]): a[0].spook()
	_alarms = _alarms.filter(func(a: Array) -> bool: return a[1] > 0.0)
	if fright != null and (not is_instance_valid(fright) or fright.down() or fright.p2().distance_to(centre) > 130.0): fright = null
	for m in members: m.settle = maxf(m.settle - dt, 0.0); m.think(dt, lions)      # the living too: otherwise a herd you once came near never rests again
	for m in members.duplicate():                                  # carcasses fade from the world once left behind
		if m.state == Prey.DEAD and not lions.any(func(l: Lion) -> bool: return l.hunt.prey == m) and (m.meat <= 0.0 and m.dead_for > 900.0 or m.dead_for > (2400.0 if m.stored else 240.0)) and cam_dist(m.position) > 35.0: members.erase(m); m.queue_free()
	if alive() < count:
		_respawn += dt / (1.0 + 4.0 * Weather.lean)      # hardly any young in a drought
		if _respawn > 75.0:
			_respawn = 0.0; var away := (centre - Vector2(lion.position.x, lion.position.z)).normalized(); var at := Savanna.keep(centre + away * 35.0, 60.0)
			if at.distance_to(Vector2(lion.position.x, lion.position.z)) > 70.0: _spawn(at)
## One startled animal sets off the rest, nearest first.
func alarm(from: Prey, lag := 0.05) -> void:
	for m in members: if m != from and m.state < Prey.FLEE: _alarms.append([m, lag + from.p2().distance_to(m.p2()) * 0.035 * randf_range(0.7, 1.6)])
func roar_heard(at: Vector3) -> void:
	if asleep: return
	for m in members:
		var d := m.position.distance_to(at)
		if d < 45.0: _alarms.append([m, d * 0.01 + randf() * 0.4])
		elif d < 110.0 and m.state == Prey.GRAZE: m.aware = maxf(m.aware, 0.6)
func can_charge() -> bool: return kind == "buffalo" and not lions.any(func(l: Lion) -> bool: return l.hunt.state == Hunt.FINISH) and not members.any(func(m: Prey) -> bool: return m.state == Prey.CHARGE)
## A herd-mate comes to the rescue of a held buffalo.
func rescue(victim: Prey) -> bool:
	if not can_charge(): return false
	var best: Prey = null; var bd := 45.0
	for m in members:
		var d := m.p2().distance_to(victim.p2())
		if m != victim and (m.state == Prey.FLEE or m.state == Prey.ALERT) and d < bd: bd = d; best = m
	if best: best.foe = victim.holders.pick_random(); best.state = Prey.CHARGE; best._timer = 6.0; best.say()
	return best != null
func steer(m: Prey, want: Vector2) -> Vector2:
	var s := Vector2.ZERO; var p := m.p2(); var w := want.normalized(); var look := 3.0 + m.speed * 0.75
	for o in members:
		if o == m: continue
		var d := p - o.p2(); var l := d.length(); var gap := (2.6 if m.speed > 3.0 else 2.2) * room
		if l < gap and l > 0.01: s += d / l * (gap - l) / gap * 1.6
	for o: Vector3 in world.near(p):
		var q := Vector2(o.x, o.y) - p; var a := q.dot(w)
		if a < -0.5 or a > look: continue
		var side := q - w * a; var clear: float = o.z + 0.65 + 0.45 * room; var l := side.length()
		if l < clear: s -= (side / maxf(l, 0.05)) * (1.0 - l / clear) * 1.8 * (1.3 - a / look)
	var w0 := Savanna.pool_at(p); var q := (p - Vector2(w0.x, w0.y)) / w0.w
	if q.length() < 17.0: s += q.normalized() * (17.0 - q.length()) * 0.30
	if p.length_squared() > 90000.0: var o2 := p.length() - Savanna.reach(p) + 70.0; if o2 > 0.0: s -= p.normalized() * o2 * 0.08
	return s
func unblock(m: Prey, p: Vector2) -> Vector2:
	for o: Vector3 in world.near(p):
		var d := p - Vector2(o.x, o.y); var r: float = o.z + (0.45 if m == null or room == 1.0 else maxf(m.rig.half_width * m.scale.x, 0.45))
		if d.length_squared() < r * r: p = Vector2(o.x, o.y) + d.normalized() * r
	if m:
		for o in members:
			if o == m or o.down(): continue
			var d := p - o.p2(); var l := d.length()
			if l < 0.95 * room and l > 0.01: p += d / l * (0.95 * room - l) * (0.35 if room == 1.0 else 0.06)
	return p
