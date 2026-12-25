class_name Hyena
extends Prey
## Scavenger. The clan drifts about until it smells a kill, rings it, grows bolder the longer you let it,
## and eats what you leave. A roar or a rush sends it running. Hunted and killed like any other animal.
var _dir := 1.0
var _bite := 0.0
func think(dt: float, lions: Array[Lion]) -> void:
	if state == FLEE or state >= HELD: super.think(dt, lions); return
	lions = lions.filter(func(l: Lion) -> bool: return l.health > 0.0)
	if lions.is_empty(): return
	_bite -= dt; state = GRAZE; aware = 0.0; _timer -= dt; rig.alert = 0.0; rig.struggle = 0.0; rig.look_at_point = Vector3.INF
	var clan := herd as Clan; var near := lions[0]; var d := INF
	for l in lions:
		var r := l.position.distance_to(position)
		if r < d: d = r; near = l
	var to := (Vector2(near.position.x, near.position.z) - p2()).normalized(); var rush := near.speed * Vector2(-sin(near.heading), -cos(near.heading)).dot(-to)
	if d < 5.0 and near.hunt.state != Hunt.EAT and clan.bold < 0.9 or d < 16.0 and rush > 5.0: bolt(); return
	var want := Vector2.ZERO; var goal := 0.0; var food := clan.food; rig.graze = 0.0
	if clan.quarry != null and is_instance_valid(clan.quarry):          # run down a lone cub from all sides
		var q := clan.quarry; var i := clan.members.find(self); var v := Vector2(q.position.x, q.position.z) - p2(); var gap := v.length(); rig.look_at_point = q.position + Vector3.UP * 0.4 * q.size
		if gap > 6.0: want = v.normalized() + Vector2(-v.y, v.x).normalized() * (0.35 * float(i % 3 - 1)); goal = 11.0 if gap < 38.0 else 5.4
		elif gap > 0.75 + 0.55 * q.size: want = v.normalized(); goal = maxf(q.speed + 1.6, 2.4)
		else:
			want = v.normalized() * 0.02; rig.graze = 0.45
			if _bite <= 0.0: _bite = randf_range(1.1, 1.9); say(0.6); q.mind.bitten(self)
		if randf() < dt * 0.12: say()
	elif food:
		var v := food.p2() - p2(); var gap := v.length(); var guard := INF
		for l in lions: guard = minf(guard, Vector2(l.position.x, l.position.z).distance_to(food.p2()))
		var ring := 2.0 if guard > 16.0 else lerpf(19.0, 2.0, clan.bold)
		if gap > ring + 14.0: want = v.normalized(); goal = 4.6
		elif ring < 3.0:
			var q := food.nearest(position); var e := Vector2(q.x, q.z) - p2(); var touch := food.rig.half_width + 0.75
			if e.length() > touch + 0.35: want = e.normalized(); goal = clampf(e.length(), 0.9, 4.0)
			else: want = e.normalized() * 0.02; rig.graze = 1.0; food.meat = maxf(food.meat - dt * 0.012, 0.0); if randf() < dt * 0.05: say()
		else:                                                     # pace round it, eyes on the lion
			if _timer <= 0.0: _timer = randf_range(3.0, 8.0); _dir = [-1.0, 0.0, 1.0].pick_random()
			want = Vector2(-v.y, v.x).normalized() * _dir + v.normalized() * clampf((gap - ring) * 0.3, -1.0, 1.0); goal = 1.5 if absf(gap - ring) < 4.0 or gap < ring else 3.2
			if _dir == 0.0 and absf(gap - ring) < 3.0: want = to * 0.02; goal = 0.0
			if randf() < dt * 0.05: say()
		rig.look_at_point = near.position + Vector3.UP * 0.8 if d < 30.0 and rig.graze < 0.5 else Vector3.INF
	else:
		if _timer <= 0.0: _timer = randf_range(5.0, 14.0); _goal = clan.anchor + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 9.0); if randf() < 0.12: say()
		var v := _goal - p2()
		if d < 26.0: want = -to; goal = 2.6; rig.look_at_point = near.position + Vector3.UP * 0.8
		elif v.length() > 2.0: want = v.normalized(); goal = 3.4 if v.length() > 14.0 else 1.3
	if want.length() > 0.1:
		if _tick % 3 == 0: _steer = herd.steer(self, want)
		want = want.normalized() + _steer
	_move(dt, want, goal); _animate(dt)
func bolt() -> void: state = FLEE; _calm = 0.0; rig.graze = 0.0; (herd as Clan).bold *= 0.5; say(0.8)
