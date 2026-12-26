class_name Cattle
extends Herd
## A village's herd. By the hour it is in the thorn pen, on its way along the trail, or out at the pasture. Without a trail it is a herd like any other.
var day: Daytime
var trail := PackedVector2Array()        # pen, pen gate, gate of the village ... pasture. Set by the village
var gate_at := 0.0                       # how far along the trail the outer gate is
var ring := Vector3.ZERO                 # the village: x, z, radius
var room_in := 6.0                       # how far from the middle of the pen they stand
var led := false                         # walking in line
var pace := 1.6
var along := 0.0                         # where on the trail the first one home is; the others follow GAP apart
var full := 0                            # how many the village keeps
var _long := 0.0; var _still := 0.0; var _bought := -1.0
var shift := 0.0                         # after a loss: out so many hours later, home so many earlier
var stay := false                        # kept in the pen, or driven home at once
var homeward := false
signal bought(n: int)
const GAP := 1.9
const LEAVE := Vector2(6.2, 8.9); const RETURN := Vector2(15.4, 18.1)      # hours: setting out .. there
func _make() -> Prey:
	var c := Cow.new(); var had := members.map(func(m: Prey) -> int: return (m as Cow).slot)
	while had.has(c.slot): c.slot += 1
	return c
func young_at(_i: int) -> bool: return members.size() % 7 == 6 or members.size() % 7 == 3 and members.size() > 7
func _ready() -> void:
	full = count; super._ready(); if not trail.is_empty(): follow(trail, gate_at, ring, room_in)
## Gives the herd its daily way. pts[0] is the middle of the pen, the last one the pasture.
func follow(pts: PackedVector2Array, gate: float, village: Vector3, pen: float) -> void:
	trail = pts; gate_at = gate; ring = village; room_in = pen; _long = 0.0; home = pts[0]
	for i in pts.size() - 1: _long += pts[i].distance_to(pts[i + 1])
	if is_inside_tree(): place()
func _near_home() -> float: return -GAP * members.size()
## 0 at home .. 1 at the pasture, by the clock.
func due() -> float: var h := day.hour if day else 12.0; return 0.0 if stay else smoothstep(LEAVE.x + shift, LEAVE.y + shift, h) * (1.0 - smoothstep(RETURN.x - shift, RETURN.y - shift, h))
func at_home() -> bool: return _long > 0.0 and along <= _near_home() + 0.5
func out() -> bool: return along >= _long - 0.5
func on_trail(a: float) -> Vector2:
	for i in trail.size() - 1:
		var l := trail[i].distance_to(trail[i + 1]); if a <= l or i == trail.size() - 2: return trail[i].lerp(trail[i + 1], clampf(a / l, 0.0, 1.0))
		a -= l
	return trail[0]
## Where number i stands when the herd has come this far.
func spot(i: int, a: float) -> Vector2:
	var turn := i * 2.39996; var q := sqrt((i + 0.6) / maxf(full, 1.0))
	if a <= 0.0: return trail[0] + Vector2.from_angle(turn) * room_in * q
	if a >= _long: return trail[-1] + Vector2.from_angle(turn) * spread * q
	var f := (on_trail(a + 1.0) - on_trail(a - 1.0)).normalized(); return on_trail(a) + Vector2(-f.y, f.x) * (members[mini(i, members.size() - 1)] as Cow).side * clampf(absf(a - gate_at) * 0.25, 0.5, 2.6)
## The next step for one of them: along the trail, even if it has run far from it. Nobody walks through the thorns.
func place_of(c: Cow) -> Vector2:
	var goal := clampf(along + c.slot * GAP, 0.0, _long); var p := c.p2(); var best := 0.0; var bd := INF; var s := 0.0; var inner := p.distance_to(Vector2(ring.x, ring.y)) < ring.z
	for i in trail.size() - 1:
		var a := trail[i]; var v := trail[i + 1] - a; var l := v.length(); var t := clampf((p - a).dot(v) / (l * l), 0.0, 1.0); var k := s + t * l; k = minf(k, gate_at) if inner else maxf(k, gate_at + 5.0); s += l
		var d := on_trail(k).distance_to(p); if d < bd - 0.01: bd = d; best = k
	if absf(goal - best) < 7.0 and bd < 6.0 or best <= 0.5 and goal <= 0.0: return spot(c.slot, goal)
	return on_trail(best + clampf(goal - best, -6.0, 6.0)) if bd < 6.0 else on_trail(best)
func seen() -> bool: var p := Vector3(centre.x, world.ground(centre.x, centre.y), centre.y); return cam_dist(p) < 45.0 or cam_dist(p) < 220.0 and on_screen(p)
## Everybody where the clock wants them, at once.
func place() -> void:
	if _long <= 0.0: return
	along = lerpf(_near_home(), _long, due()); homeward = day.hour > 12.0; led = not at_home() and not out(); var c := Vector2.ZERO
	for m: Cow in members:
		if not m.alive() or m.state == Prey.HELD or m.carrier != null: continue
		var a := clampf(along + m.slot * GAP, 0.0, _long); var p := unblock(null, spot(m.slot, a)); m.position = Vector3(p.x, world.ground(p.x, p.y), p.y); m._goal = p; c += p
		if led: var f := (on_trail(a + 1.0) - on_trail(a - 1.0)) * (-1.0 if day.hour > 12.0 else 1.0); m.heading = atan2(-f.x, -f.y)
		m.rotation.y = m.heading; m.state = Prey.GRAZE; m.aware = 0.0; m.speed = 0.0; m.breath = 1.0; m._timer = randf_range(1.0, 9.0); m.rig.lie = 1.0 if at_home() and Savanna.daylight < 0.5 and m.slot % 5 != 4 else 0.0; m.rig._lay = m.rig.lie; m.rig.reset_pose()
	centre = c / alive() if alive() > 0 else trail[0]; anchor = centre
## Even in a panic they stay behind the thorns of their pen.
func unblock(m: Prey, p: Vector2) -> Vector2:
	p = super.unblock(m, p); if m and at_home() and m.p2().distance_to(trail[0]) < pen: p = trail[0] + (p - trail[0]).limit_length(pen - 1.3)
	return p
var pen := 0.0                           # radius of its fence
func forget() -> void: super.forget(); _alarms.clear(); place()
func _doze(dt: float) -> bool:
	if _long <= 0.0: return super._doze(dt)
	var was := asleep
	if was: along = lerpf(_near_home(), _long, due()); centre = on_trail(clampf(along, 0.0, _long)); anchor = centre
	var r := super._doze(dt); if was and not asleep: place()
	return r
func _move_on() -> void:
	if _long <= 0.0: super._move_on(); return
	_stay = randf_range(50.0, 110.0); anchor = trail[-1] + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 22.0) if out() else centre
func _physics_process(dt: float) -> void:
	count = alive()                                           # a lost cow is not simply there again: the village has to raise or buy one
	if count < full and day:
		if _bought < 0.0: _bought = day.days
		elif day.days - _bought > (2.5 if count <= 2 else 6.0) and not seen():      # nearly all of them lost: they put their money together and buy a small herd
			var n := mini(6 if count <= 2 else 1, full - count); _bought = minf(_bought + 6.0, day.days)
			for i in n: _spawn(trail[0] if _long > 0.0 else centre); members[-1].visible = not asleep
			place(); bought.emit(n)
	else: _bought = -1.0
	super._physics_process(dt)
	if asleep or _long <= 0.0: return
	if count == 0: along = _near_home(); centre = trail[0]; anchor = centre; led = false; return      # nobody left to lead
	var goal := lerpf(_near_home(), _long, due()); var gap := goal - along; if absf(gap) > 1.0: homeward = gap < 0.0
	var fear := false; var behind := 0.0
	for m: Cow in members:
		if m.state != Prey.GRAZE and m.alive(): fear = true
		elif m.alive(): behind = maxf(behind, m.p2().distance_to(place_of(m)) if Engine.get_physics_frames() % 20 == 0 else 0.0)
	if Engine.get_physics_frames() % 20 == 0: _behind = behind
	if absf(gap) > 40.0 and not fear and not seen(): place(); return
	if absf(gap) > 0.3 and not fear and _behind < 9.0: along += clampf(gap, -1.0, 1.0) * minf(pace, absf(gap) / dt) * dt
	_still = 30.0 if absf(gap) > 1.0 else _still - dt; led = _still > 0.0
var _behind := 0.0
