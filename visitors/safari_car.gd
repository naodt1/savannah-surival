class_name SafariCar
extends AnimatableBody3D
## One safari car: follows its route like a real one (it steers, rolls and springs), waits for whatever is in the way, stops to watch.
enum {DRIVE, WATCH, PARKED, FLEE, BACK}
const PAINTS := [Color(0.245, 0.275, 0.155), Color(0.47, 0.395, 0.265), Color(0.165, 0.195, 0.125), Color(0.40, 0.375, 0.30)]
const HALF := 1.02                 # half its width with the mirrors
var V: Visitors
var number := 0
var out := false                   # somewhere in the park
var real := false                  # near enough to be drawn and to think
var pause := 0.0                   # seconds until it comes back into the park
var state := DRIVE
var ring := {}
var at := 0.0                      # where along the route, in points
var speed := 0.0
var heading := 0.0
var rear := Vector2.ZERO           # the middle of the back axle: this is what follows the route
var subject: Node3D                # what everyone looks at
var crew: Array[Dictionary] = []
var kit := {}
var busy := false                  # on its way somewhere: it does not stop for animals
var keep := false                  # always the same people: they stay with the car, seen or unseen
var fear := 0.0                    # seconds until they dare to slow down again
var _late := 0.0; var _back := false; var _cry := 0.0
var lane := 0.0                    # metres left of the middle of the track
var _lane_to := 0.0; var _steer := 0.0; var _temper := 1.0; var _stay := 0.0; var _tired := 0.0; var _was := INF; var _stuck := 0.0; var _gap := INF; var _found := []
var _y := 0.0; var _vy := 0.0; var _pitch := 0.0; var _vp := 0.0; var _roll := 0.0; var _vr := 0.0; var _was_y := 0.0; var _acc := 0.0; var _still := 0.0; var _g := PackedFloat32Array([0, 0, 0, 0]); var _spin := 0.0
var _parts: Array[MeshInstance3D] = []; var _beam: SpotLight3D; var _dust: GPUParticles3D; var _sound: AudioStreamPlayer3D; var _click: AudioStreamPlayer3D
var _lamps := 0.0; var _brake := 0.0; var _shown := Vector2(-1, -1); var _marks: Array[Vector3] = []; var _tick := randi() % 12; var _due := 0.0; var _cast := 0

func _ready() -> void:
	collision_layer = 2; collision_mask = 0; sync_to_physics = false; kit = V.kit.car(); add_child(kit.node); _cast = randi()
	for m: MeshInstance3D in CarKit._meshes(kit.node, []):
		_parts.append(m); m.lod_bias = 0.7; if m.visibility_range_end == 0.0: m.visibility_range_end = Visitors.FAR + 20.0
	var paint: Color = PAINTS[number % PAINTS.size()]; var dirt := randf_range(0.55, 0.95)
	if not V.kit.own: for m in _parts: m.set_instance_shader_parameter("paint", paint); m.set_instance_shader_parameter("grime", dirt)
	for b in [[Vector3(1.80, 1.0, 4.85), Vector3(0, 0.66, 0.03)], [Vector3(1.66, 0.86, 3.05), Vector3(0, 1.58, 0.92)]]:
		var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = b[0]; c.shape = s; c.position = b[1]; add_child(c)
	_beam = SpotLight3D.new(); _beam.position = Vector3(0, 0.90, -2.35); _beam.rotation.x = -0.055; _beam.spot_range = 46.0; _beam.spot_angle = 40.0; _beam.spot_angle_attenuation = 0.55; _beam.spot_attenuation = 0.7; _beam.light_color = Color(1.0, 0.87, 0.66); _beam.light_energy = 0.0; _beam.visible = false; _beam.distance_fade_enabled = true; _beam.distance_fade_begin = 140.0; _beam.distance_fade_length = 40.0; add_child(_beam)
	_dust = CarDust.make(); _dust.position = Vector3(0, 0.25, kit.base * 0.5 + 0.35); add_child(_dust)
	if V.kit.engine: _sound = AudioStreamPlayer3D.new(); _sound.stream = V.kit.engine; _sound.unit_size = 7.0; _sound.max_distance = 260.0; add_child(_sound)
	if V.kit.shutter: _click = AudioStreamPlayer3D.new(); _click.stream = V.kit.shutter; _click.unit_size = 2.5; _click.max_distance = 45.0; _click.position = Vector3(0, 2.3, 0.8); add_child(_click)
	_show(false)
func flat() -> Vector2: return Vector2(position.x, position.z)
func fwd() -> Vector2: return Vector2(-sin(heading), -cos(heading))
func middle() -> Vector2: return rear + fwd() * float(kit.base) * 0.5
func _show(on: bool) -> void:
	real = on; visible = on; process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for c in get_children(): if c is CollisionShape3D: c.set_deferred("disabled", not on)
	if not on: _empty(); _mark(false); _dust.emitting = false; if _sound: _sound.stop()

# ---------------------------------------------------------------- coming and going
func start(r: Dictionary, k: int) -> void:
	ring = r; at = k; out = true; state = DRIVE; _temper = randf_range(0.72, 1.0); _tired = 0.0; _stay = 0.0; subject = null; lane = 0.0; _cast = randi(); _put()
## Stands for good beside a viewpoint.
func park(p: Vector2, h: float) -> void:
	out = true; state = PARKED; heading = h; rear = p - fwd() * float(kit.base) * 0.5; speed = 0.0; position = Vector3(p.x, V.world.ground(p.x, p.y), p.y); _settle()
func go_home() -> void: out = false; pause = randf_range(40.0, 160.0); _show(false)
func _point(i: float) -> Vector2:
	var n: int = ring.p.size(); var k := floori(i)
	if ring.get("open", false): k = clampi(k, 0, n - 2); return ring.p[k] + (ring.p[k + 1] - ring.p[k]) * (i - k)      # a way that ends
	return ring.p[posmod(k, n)].lerp(ring.p[posmod(k + 1, n)], i - k)
## The same place counted round the route, or kept on a way that ends.
func _wrap(i: float) -> float: return clampf(i, 0.0, ring.p.size() - 1.0) if ring.get("open", false) else fposmod(i, ring.p.size())
func _next(a: PackedFloat32Array) -> float: var i := int(at) + 1; return a[mini(i, a.size() - 1) if ring.get("open", false) else i % a.size()]
func arrived() -> bool: return ring.get("open", false) and at >= ring.p.size() - 3.2 and absf(speed) < 0.4
func _along(i: float) -> Vector2: return (_point(i + 0.6) - _point(i - 0.6)).normalized()
func _put() -> void:
	var d := _along(at); heading = atan2(-d.x, -d.y); rear = _point(at); var p := middle(); position = Vector3(p.x, V.world.ground(p.x, p.y), p.y); _settle()
func _settle() -> void:
	_y = _probe(true); _was_y = _y; _vy = 0.0; _vp = 0.0; _vr = 0.0; _pitch = atan2((_g[0] + _g[1] - _g[2] - _g[3]) * 0.5, kit.base); _roll = atan2((_g[1] + _g[3] - _g[0] - _g[2]) * 0.5, kit.track); _still = 0.0; _pose(0.0)

func step(dt: float) -> void:
	_tick += 1
	if not out: pause -= dt; return
	var d := position.distance_to(V.eye())
	if real and d > Visitors.FAR: _show(false)
	elif not real and d < Visitors.NEAR:
		if state != PARKED: _put()
		_show(true)
	if not real: _afar(dt); return
	_people(dt, d)
	if state == PARKED:
		_still += dt; if _still < 2.0: _springs(dt)
		_lights(dt, false); return
	if state == BACK:                                          # into its place, the way it came out
		_still = 0.0; var l := V.nearest_lion(flat()); speed = move_toward(speed, 0.0 if at < 0.25 or l and Vector2(l.position.x, l.position.z).distance_to(rear - fwd() * 1.5) < 4.0 else -minf(1.9, 0.35 + at * 0.7), 1.4 * dt); if speed < -0.001: _reverse(dt)
		_brake = 0.6; _springs(dt); _lights(dt, true); _hear(dt); return
	if _tick % 6 == 0 and state != FLEE and V.frightful(middle()): scare()
	if _tick % 12 == 0: _look_out()
	var goal := _wish(dt); var was := speed
	speed = move_toward(speed, goal, (3.0 if state == FLEE and (goal > speed and speed >= 0.0 or goal < 0.0 and speed <= 0.0) else 1.1 if goal > speed and state != FLEE else 5.0 if state == FLEE else 6.5 if _gap < 1.5 else 3.2 if _gap < 6.0 else 2.4 if state == WATCH else 1.7) * dt); _acc = lerpf(_acc, (speed - was) / dt, 1.0 - exp(-6.0 * dt)); _brake = 1.0 if goal < speed - 0.05 or state == DRIVE and speed < 0.05 else 0.0
	if speed > 0.001: _still = 0.0; _follow(dt)
	elif speed < -0.001: _still = 0.0; _reverse(dt)
	else: _still += dt
	if _still < 2.5: _springs(dt)
	_lights(dt, true); _hear(dt)
## Only a point on its way. Now and then it stands still for a while, as if there were something to see.
func _afar(dt: float) -> void:
	if state == PARKED or _tick % 10: return
	dt *= 10.0; _stay -= dt
	if _stay > 0.0: return
	if not busy and randf() < dt / 240.0: _stay = randf_range(25.0, 90.0)
	if state == BACK: at = 0.0; return
	at = _wrap(at + _next(ring.v) * _temper * 0.85 * dt / Visitors.STEP); if at >= ring.p.size() - 3.2: speed = 0.0
	var p := _point(at); position = Vector3(p.x, V.world.ground(p.x, p.y), p.y)

# ---------------------------------------------------------------- the guide's eyes
## Five times a second: what is in the way, and is there something worth stopping for?
func _look_out() -> void:
	var here := middle(); _found = V.about(here, 75.0); _tired -= 0.2; 
	if speed > 0.2 or _stuck > 2.0: V.make_way(here + fwd() * 1.5, _found)
	_gap = _room(_found); _mark(speed < 0.05 and _still > 0.5)
	if subject and not is_instance_valid(subject): subject = null
	if state == FLEE: return
	if state == WATCH:
		_stay -= 0.2; var s := V.sight(here, 95.0, _found)
		if s == null: _stay = minf(_stay, 4.0)
		else: subject = s
		if V.cars.any(func(o: SafariCar) -> bool: return o != self and o.state == WATCH and o.flat().distance_to(here) < 40.0) and _stay < 5.0 and randf() < 0.02: _stay += 12.0      # company
		if _stay <= 0.0 and _gap > 3.0: state = DRIVE; _tired = 130.0; subject = null
		return
	var s: Node3D = V.sight(here, 70.0, _found) if _tired <= 0.0 and not busy else null
	if s == null: _was = INF; subject = null; return
	if s != subject: subject = s; _was = INF
	var d := here.distance_to(Vector2(s.position.x, s.position.z)); var keep := 28.0 if s is Lion else 38.0
	if d < keep or d > _was + 0.4 and speed > 0.5: state = WATCH; _stay = randf_range(28.0, 75.0); _was = INF; for c in crew: c.t = randf_range(0.5, 4.0)
	_was = minf(_was, d)
## Metres of free track ahead. Things that move are also looked at where they will be in a moment.
func _room(found: Array) -> float:
	var best := INF; var here := middle(); var ahead := speed * speed / 3.0 + 16.0; var pts := PackedVector2Array(); var f := at + float(kit.base) * 0.5 / Visitors.STEP
	for i in range(0, int(ahead / Visitors.STEP) + 2): var d := _along(f + i); pts.append(_point(f + i) + Vector2(d.y, -d.x) * move_toward(lane, _lane_to, i * Visitors.STEP * 0.5))
	for t: Array in found:
		var lies: bool = t[0] is Lion; var gap := 7.0 if lies else 5.0 if t[3] < 1.0 else 14.0
		if _stuck > (3.0 if busy else 25.0) and not lies: gap *= 0.55
		var l := Vector2((t[1] - here).dot(Vector2(-fwd().y, fwd().x)), (t[1] - here).dot(fwd())); l.x += _steer * maxf(l.y, 0.0) * 0.5
		if l.y > 0.0 and l.y < 4.2 + t[3] and absf(l.x) < HALF + t[3] + 0.3: best = minf(best, 0.0)      # right in front of the bumper, whatever the route says
		if lies and state == FLEE and l.y < 2.2: continue      # one who runs behind or beside them is a reason to go, not to stop
		for q: Vector2 in ([t[1]] if lies and state == FLEE else [t[1], t[1] + t[2] * 0.7, t[1] + t[2] * 1.4]):
			if q.distance_to(here) > ahead + 4.0: continue
			for i in pts.size():
				if pts[i].distance_to(q) < HALF + t[3] + 0.45: best = minf(best, i * Visitors.STEP - 2.45 - gap); break
	for o in V.traffic():
		if o == self or not o.real or o.middle().distance_to(here) > ahead + 6.0: continue
		var facing := o.fwd().dot(fwd()); var side := (o.middle() - here).dot(Vector2(fwd().y, -fwd().x)); var fore := (o.middle() - here).dot(fwd())
		if facing < -0.3:                                      # it comes towards us: both keep left
			if fore > -4.0: _lane_to = 1.45
			if absf(side) > 2.3: continue
		if fore > 0.0:
			if busy and o.state == WATCH and fore < 14.0 and _stuck > 1.5: o.state = DRIVE; o.subject = null; o._tired = 130.0; o._temper = 1.0; o._mark(false)      # they let them through: on they go
			for i in pts.size(): if pts[i].distance_to(o.middle()) < 2.2: best = minf(best, i * Visitors.STEP - 2.45 - 2.45 - 4.5); break
	return best
func _wish(dt: float) -> float:
	if state == FLEE: return _away(dt)
	if state == WATCH: return 0.0
	var v: float = _next(ring.v) * _temper
	if subject: v = minf(v, 4.2)
	if absf(_lane_to) > 2.0 or absf(lane) > 2.0: v = minf(v, 1.6)      # past a sleeper on tiptoe
	if _gap < INF: v = minf(v, sqrt(maxf(0.0, 2.0 * 1.5 * maxf(_gap, 0.0)))); if _gap < 0.4: v = 0.0
	_stuck = _stuck + dt if speed < 0.8 and _gap < 8.0 else maxf(_stuck - dt * 4.0, 0.0) if speed > 1.5 or _gap == INF else _stuck
	if _tick % 60 == 0:
		if _stuck > (6.0 if busy else 40.0): _go_round()
		elif speed > 1.0 and not V.cars.any(func(o: SafariCar) -> bool: return o != self and o.real and o.fwd().dot(fwd()) < 0.0 and o.middle().distance_to(middle()) < 45.0) and _found.all(func(t: Array) -> bool: return t[1].distance_to(middle()) > 9.0): _lane_to = 0.0
	return v
## Somebody has gone to sleep on the track: past them, slowly, where there is room.
func _go_round() -> void:
	_mark(false)
	for l: float in [3.2, -3.2]:
		var free := true; var f := at + 1.0
		for i in 8:
			var d := _along(f + i); var p := _point(f + i) + Vector2(d.y, -d.x) * l
			if not V.world.is_free(p, 1.2) or _found.any(func(t: Array) -> bool: return t[1].distance_to(p) < HALF + t[3] + 1.0): free = false; break
		if free: _lane_to = l; return

# ---------------------------------------------------------------- a lion comes at them
## The guide puts his foot down. A lion at full gallop is a little faster, but not for long.
func scare() -> void:
	if state == PARKED or not real: return
	fear = 7.0; if state == FLEE: return
	state = FLEE; _late = randf_range(0.3, 0.7); _back = false; _lane_to = 0.0; _stuck = 0.0; subject = V.lion; _mark(false); _cry = randf_range(2.5, 4.0)
	V.cried.emit(self, true, true); cry()
func cry() -> void:
	var l := crew.filter(func(c: Dictionary) -> bool: return c.n != null and c.i > 0); if not l.is_empty(): var n: Node3D = l.pick_random().n; V.cried.emit(n, n is Tourist and n.woman, false)
func _away(dt: float) -> float:
	var to := Vector2(V.lion.position.x, V.lion.position.z) - middle(); var d := to.length(); var fore := to.dot(fwd()); var side := absf(to.dot(Vector2(-fwd().y, fwd().x)))
	fear = 7.0 if V.lion.rushing(middle(), 60.0) or d < 14.0 and V.lion.speed > 0.8 else fear - dt; _late -= dt; _cry -= dt
	if fear <= 0.0 and speed >= 0.0: state = DRIVE; _tired = 110.0; subject = null; return speed
	if _cry <= 0.0 and d < 26.0: _cry = randf_range(2.5, 6.0); cry()
	if _late > 0.0: return maxf(speed, 0.0)
	if _back: _back = fore > 1.0 and d < 42.0 and side < 11.0
	elif fore > 0.0 and fore < 26.0 and side < 4.5 and _gap < 6.0: _back = true      # he stands in the way: back, quickly
	if _back: return -6.5 if _free_behind() else 0.0
	var v: float = _next(ring.w); return 0.0 if _gap < 0.4 else minf(v, sqrt(2.0 * 3.2 * _gap)) if _gap < INF else v
func _free_behind() -> bool:
	var here := middle(); var spots: Array = _found.map(func(t: Array) -> Vector2: return t[1]); for o in V.traffic(): if o != self and o.real: spots.append(o.middle())
	return spots.all(func(q: Vector2) -> bool: var l := q - here; var y := -l.dot(fwd()); return y < 1.0 or y > 11.0 or absf(l.dot(Vector2(-fwd().y, fwd().x))) > 2.4)
## Backwards the back axle leads, and it keeps to the route.
func _reverse(dt: float) -> void:
	at = _wrap(at + speed * dt / Visitors.STEP); var d := _along(at); lane = move_toward(lane, 0.0, dt); var was := heading
	rear += fwd() * speed * dt; var off := (_point(at) + Vector2(d.y, -d.x) * lane - rear); off -= fwd() * off.dot(fwd()); rear += off * (1.0 - exp(-0.8 * dt))
	heading = wrapf(lerp_angle(heading, atan2(-d.x, -d.y), 1.0 - exp(-2.5 * dt)), -PI, PI); _steer = move_toward(_steer, clampf(atan(float(kit.base) * angle_difference(was, heading) / (speed * dt)), -0.6, 0.6), dt * 1.2); _spin = fposmod(_spin + speed * dt / float(kit.radius), TAU)

# ---------------------------------------------------------------- driving
func _follow(dt: float) -> void:
	for i in 4:                                               # the nearest place on the route, never backwards
		var d := _along(at); var on := (rear - _point(at)).dot(d); if on > 0.02: at = _wrap(at + minf(on, 1.0) / Visitors.STEP)
		else: break
	lane = move_toward(lane, _lane_to, dt * 0.5 * minf(speed, 3.0)); var ahead := 3.4 + speed * 0.55; var k := at + ahead / Visitors.STEP; var dir := _along(k); var to := _point(k) + Vector2(dir.y, -dir.x) * lane - rear
	var a := angle_difference(heading, atan2(-to.x, -to.y)); var want := atan(2.0 * float(kit.base) * sin(a) / maxf(to.length(), 1.0)); _steer = move_toward(_steer, clampf(want, -0.62, 0.62), dt * (1.7 if state == FLEE else 0.85))
	heading = wrapf(heading + speed * tan(_steer) / float(kit.base) * dt, -PI, PI); rear += fwd() * speed * dt; _spin = fposmod(_spin + speed * dt / float(kit.radius), TAU)
## Height of the ground under each wheel, with the small ruts of a dirt track. Returns the middle.
func _probe(calm := false) -> float:
	var f := fwd(); var r := Vector2(-f.y, f.x) * float(kit.track) * 0.5
	for i in 4:
		var p := rear + (f * float(kit.base) if i < 2 else Vector2.ZERO) + (r if i % 2 else -r)
		_g[i] = V.world.ground(p.x, p.y); if not calm: _g[i] += (sin(p.x * 1.9 + i * 2.0) + sin(p.y * 2.3 + i) + sin((p.x + p.y) * 4.7)) * 0.008
	return (_g[0] + _g[1] + _g[2] + _g[3]) * 0.25
func _springs(dt: float) -> void:
	var y := _probe(); var vy := (y - _was_y) / dt if speed != 0.0 else 0.0; _was_y = y; var side := speed * speed * tan(_steer) / float(kit.base)
	var tp := atan2((_g[0] + _g[1] - _g[2] - _g[3]) * 0.5, kit.base) + clampf(_acc, -4.0, 2.0) * 0.0085; var tr := atan2((_g[1] + _g[3] - _g[0] - _g[2]) * 0.5, kit.track) - side * 0.011
	_vy += ((y - _y) * 95.0 + (vy - _vy) * 7.0) * dt; _y += _vy * dt; _vp += ((tp - _pitch) * 80.0 - _vp * 6.0) * dt; _pitch += _vp * dt; _vr += ((tr - _roll) * 75.0 - _vr * 5.5) * dt; _roll += _vr * dt
	_y = clampf(_y, y - 0.16, y + 0.16); _pose(dt)
func _pose(_dt: float) -> void:
	var p := middle(); var x := Transform3D(Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll), Vector3(p.x, _y, p.y)); global_transform = x
	var w: Array = kit.wheels; if w.size() < 4: return
	for i in 4:
		var hub := Vector3((0.5 if i % 2 else -0.5) * float(kit.track), kit.radius, (-0.5 if i < 2 else 0.5) * float(kit.base)); var h := (x * hub).y; hub.y += clampf(_g[i] + float(kit.radius) - h, -0.13, 0.11); var n: Node3D = w[i]; n.position = hub
		var turned: bool = not V.kit.own and i % 2 == 0      # our left wheels are the right one turned round
		n.basis = Basis(Vector3.UP, _steer if i < 2 else 0.0) * Basis(Vector3.RIGHT, -_spin) * (Basis(Vector3.UP, PI) if turned else Basis())
	if kit.steer: kit.steer.basis = Basis(Vector3.RIGHT, deg_to_rad(-28.0)) * Basis(Vector3.BACK, _steer * 9.0)
## Standing still it is a thing to walk round; driving it is not.
func _mark(on: bool) -> void:
	if on == not _marks.is_empty(): return
	if on: for z: float in [-1.6, 0.0, 1.6]: var p := middle() - fwd() * z; _marks.append(Vector3(p.x, p.y, 1.15)); V.block(_marks[-1])
	else:
		for m in _marks: V.unblock(m)
		_marks.clear()

# ---------------------------------------------------------------- lights, dust, sound
func _lights(dt: float, driving: bool) -> void:
	_lamps = move_toward(_lamps, 1.0 if V.dark() and driving and state != WATCH else 0.0, dt * 4.0); var b := _brake if driving else 0.0
	_beam.visible = _lamps > 0.0; _beam.light_energy = 8.0 * _lamps * smoothstep(1.0, 0.45, Savanna.daylight)
	if Vector2(_lamps, b) != _shown and not V.kit.own: _shown = Vector2(_lamps, b); for m in _parts: m.set_instance_shader_parameter("lamps", _lamps); m.set_instance_shader_parameter("brake", b)
	var dry := (1.0 - V.day.wet()) * (1.0 - Weather.damp); var much := smoothstep(1.5, 7.5, speed) * lerpf(0.05, 1.0, dry); _dust.emitting = much > 0.06; _dust.amount_ratio = clampf(much, 0.05, 1.0)
func _hear(dt: float) -> void:
	if _sound == null: return
	var on := state != WATCH or _still < 2.5; var v := absf(speed)
	if on and not _sound.playing: _sound.play(randf() * _sound.stream.get_length())
	elif not on and _sound.playing: _sound.stop()
	_sound.pitch_scale = lerpf(_sound.pitch_scale, minf(0.75 + v * 0.09 + maxf(_acc, 0.0) * 0.12, 1.62), 1.0 - exp(-4.0 * dt)); _sound.volume_db = lerpf(-9.0, 0.0, smoothstep(0.0, 7.0, v) + (4.0 if state == FLEE else 0.0))

# ---------------------------------------------------------------- the people inside
func _people(dt: float, d: float) -> void:
	var seats: Array = kit.seats; if seats.is_empty(): return
	if d > Visitors.CROWD * 1.25:
		if state != PARKED and not keep: _empty()
	elif not keep and crew.is_empty() and state != PARKED and d < Visitors.CROWD: _fill()
	if crew.is_empty(): return
	_due -= dt; var eyes := subject if is_instance_valid(subject) else null; var spot := eyes.global_position + Vector3.UP * 0.8 if eyes else Vector3.INF; var fresh := _due <= 0.0; if fresh: _due = 0.25
	var close: Lion = V.nearest_lion(flat()) if fresh else null; if fresh: _danger = close != null and Vector2(close.position.x, close.position.z).distance_to(flat()) < 7.0 or state == FLEE
	for c in crew:
		if c.n == null:
			c.wait -= dt; if c.wait <= 0.0: _seat(c)
			continue
		var watching := eyes != null and (state != DRIVE or speed < 4.5)      # in a fright they all look back at him
		if fresh:
			c.t -= 0.25
			var may: bool = c.i > 1 and stands_for(c.i) != Vector3.ZERO
			if _danger or not may: _up(c, false)      # "sit down, please"
			elif watching and state != DRIVE and c.t <= 0.0 and not c.up and randf() < 0.5: _up(c, true)
			elif speed > 5.5 and c.up and randf() < 0.02: _up(c, false)
			if c.t <= 0.0: _busy(c, watching)
			if watching: c.n.look_at_point(spot)
			elif c.t <= 0.25: c.n.look_away()
		c.k = move_toward(c.k, 1.0 if c.up else 0.0, dt / 0.9); var k := smoothstep(0.0, 1.0, c.k); var seat: Vector3 = seats[c.i] + Vector3(0, CarKit.SINK, 0); var to: Vector3 = seat.lerp(stands_for(c.i), k) if c.k > 0.0 else seat; to.y += sin(k * PI) * 0.06; c.n.position = to
		var yaw := 0.0; if c.up and watching: var l := global_transform.affine_inverse() * spot; yaw = clampf(atan2(-(l.x - to.x), -(l.z - to.z)), -2.6, 2.6)
		c.yaw = lerp_angle(c.yaw, yaw * k, 1.0 - exp(-2.2 * dt)); c.n.rotation.y = c.yaw
var _danger := false
func stands_for(i: int) -> Vector3: return kit.stands[i] if i < kit.stands.size() else Vector3.ZERO
func _fill() -> void:
	var r := RandomNumberGenerator.new(); r.seed = _cast; var many := mini(1 + r.randi_range(3, 5), kit.seats.size()); var order := [2, 3, 4, 5, 1]
	for j in many: var i: int = 0 if j == 0 else order[j - 1]; if i < kit.seats.size(): crew.append({n = null, i = i, who = "guide" if i == 0 else ["tourist_m", "tourist_f"][r.randi() % 2], up = i > 1 and r.randf() < 0.45, k = 0.0, yaw = 0.0, t = r.randf_range(0.0, 3.0), wait = j * 0.12, thing = ["camera", "camera", "binoculars", "phone"][r.randi() % 4]})
func _seat(c: Dictionary) -> void:
	c.n = V.someone(c.who); take_in(c); c.t = randf_range(0.0, 2.0)
## Someone gets in: from now on they move with the car.
func take_in(c: Dictionary) -> void:
	c.n.reparent(self, false); c.n.rotation = Vector3(0, c.yaw, 0); c.k = 1.0 if c.up else 0.0; c.n.pace = 0.0; c.n.position = stands_for(c.i) if c.up else kit.seats[c.i] + Vector3(0, CarKit.SINK, 0)
	c.n.act("stand" if c.up else "ride", 0.0); c.n.hold(c.thing if c.up else ""); c.t = randf_range(1.0, 4.0)
func _up(c: Dictionary, on: bool) -> void:
	if c.up == on: return
	c.up = on; c.t = 0.6; c.n.act("stand" if on else "ride", 0.6); c.n.hold(c.thing if on else "")
func _busy(c: Dictionary, watching: bool) -> void:
	c.t = randf_range(3.0, 9.0)
	if not c.up: c.n.act("ride", 0.4); c.n.hold(""); return
	if not watching: c.n.act("stand" if speed > 2.0 or randf() < 0.6 else "talk", 0.5); c.n.hold(c.thing); return
	var what: String = {camera = "photo", binoculars = "binoculars", phone = "phone"}[c.thing]
	if randf() < 0.25: what = ["point", "stand", "talk"].pick_random()
	c.n.act(what, 0.45); c.n.hold(c.thing); if what == "photo" and _click and randf() < 0.6: _click.pitch_scale = randf_range(0.9, 1.1); _click.play()
## Nobody sees them now. Those who belong to the car sit in it again as soon as somebody does.
func _empty(all := false) -> void:
	for i in crew.size(): if crew[i].n: V.give_back(crew[i].n); crew[i].n = null; crew[i].wait = i * 0.03
	if all or not keep: crew.clear()
