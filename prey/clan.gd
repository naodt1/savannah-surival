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
func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if asleep: quarry = null; return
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
func roar_heard(at: Vector3) -> void:
	if asleep: return
	if members.any(func(m: Prey) -> bool: return m.alive() and m.position.distance_to(at) < 60.0): bold = 0.0; give_up(60.0)
	for m in members: if m.state == Prey.GRAZE and m.position.distance_to(at) < 60.0: (m as Hyena).bolt()
