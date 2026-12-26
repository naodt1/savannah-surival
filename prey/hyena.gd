class_name Hyena
extends Prey
## Scavenger. The clan drifts about until it smells a kill, rings it, grows bolder the longer you let it,
## and eats what you leave. A roar or a rush sends it running. Hunted and killed like any other animal.
var _dir := 1.0
var _bite := 0.0
var slot := 0; var shy := 0.0; var dash := false; var run := 0.0      # its place in the ring; keeps off for a moment; goes in for a bite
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
	if clan.mob != null and is_instance_valid(clan.mob): _mob(dt, clan, near); return
	if clan.raid != null: if d < (6.0 if not near.cub else 1.5) or d < 18.0 and rush > 4.0: clan.raid.driven(self, near); bolt(); return
	if clan.raid != null: _raid(dt, clan.raid); return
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
	_step(dt, want, goal)
func _step(dt: float, want: Vector2, goal: float) -> void:
	if want.length() > 0.1:
		if _tick % 3 == 0: _steer = herd.steer(self, want)
		want = want.normalized() + _steer
	_move(dt, want, goal); _animate(dt)
## Round him in a ring: whoever he looks at gives way, whoever is behind him comes in.
func _mob(dt: float, clan: Clan, near: Lion) -> void:
	var l := clan.mob; var c := Vector2(l.position.x, l.position.z); var v := c - p2(); var d := v.length(); var to := v / maxf(d, 0.05); var f := Vector2(-sin(l.heading), -cos(l.heading)); var faced := -f.dot(to)
	if near != l and not near.cub and near.position.distance_to(position) < 14.0: clan.end(2); return
	shy -= dt; rig.graze = 0.0; rig.look_at_point = l.position + Vector3.UP * 0.7 * l.size; var want := Vector2.ZERO; var goal := 0.0
	if l.speed > 4.0 and d < 10.0 and faced > 0.7 and shy <= 0.0: shy = randf_range(1.6, 2.6); dash = false; clan.cowed(0.07); say(0.4)      # he runs at it
	if dash:
		run += dt; var at := c - f * 0.55 * l.size; var q := at - p2(); want = q.normalized(); goal = maxf(l.speed + 2.5, 7.5) if q.length() > 1.6 else l.speed + 2.0
		if faced > 0.55 and d < 4.5 or run > 3.5: dash = false; shy = 0.8                                          # he has turned round: not now
		elif q.length() < 1.05 and absf(l.position.y - position.y) < 1.4: dash = false; shy = randf_range(1.3, 2.2); rig.graze = 0.45; _snap(); clan.bite(self)
	elif shy > 0.0: want = -to + Vector2(-to.y, to.x) * 0.5 * _dir; goal = 8.5 if d < 7.0 else 3.0 if d < 13.0 else 0.0
	else:
		if _timer <= 0.0: _timer = randf_range(3.0, 7.0); _dir = [-1.0, 1.0].pick_random()
		var n := maxi(clan.alive(), 1); var ring := lerpf(11.0, 4.6, clan.nerve) + (slot % 2) * 1.3 + (2.6 if faced > 0.5 else 0.0) + minf(l.speed, 5.0) * 0.4
		var spot := c + Vector2.from_angle(TAU * slot / n + clan._mob_t * 0.10) * ring; var q := spot - p2(); var gap := q.length()
		if d > ring + 9.0: want = to; goal = 11.5 if d > 30.0 else 7.5
		elif d < ring - 1.8: want = -to; goal = 4.0
		elif gap > 1.4: want = q.normalized() if absf(angle_difference((-to).angle(), (spot - c).angle())) < 0.7 else Vector2(-to.y, to.x) * signf(angle_difference((-to).angle(), (spot - c).angle())) * -1.0 - to * clampf((ring - d) * 0.25, -0.6, 0.6); goal = clampf(gap * 0.9, 1.0, 4.2) + l.speed * 0.6
		else: want = to * 0.02
	if randf() < dt * (0.10 + 0.16 * clan.nerve): say()
	_step(dt, want, goal)
static var _snaps: Array[AudioStream] = []; static var _yelps: Array[AudioStream] = []; var _mouth: AudioStreamPlayer3D
func _noise(l: Array[AudioStream], n: String) -> void:
	if l.is_empty(): for i in 2: l.append(load("res://audio/hyena_%s%d.wav" % [n, i + 1]))
	if _mouth == null: _mouth = AudioStreamPlayer3D.new(); _mouth.unit_size = 9.0; _mouth.position.y = 0.8; _mouth.bus = _voice.bus; add_child(_mouth)
	_mouth.stream = l.pick_random(); _mouth.pitch_scale = randf_range(0.93, 1.08); _mouth.play()
func _snap() -> void: _noise(_snaps, "snap")
func yelp() -> void: _noise(_yelps, "yelp")
## People are the goal this time.
func _raid(dt: float, r: Raid) -> void:
	shy -= dt; rig.graze = 0.0; var g := r.steer(self, dt); rig.look_at_point = g[2]; rig.graze = g[3]; if randf() < dt * 0.10: say()
	_step(dt, g[0], g[1])
## A paw lands on it.
func cuffed(by: Lion, harm: float) -> void:
	yelp(); dash = false; shy = 5.0; var c := herd as Clan; c.cowed(0.22); super.cuffed(by, harm); if c.raid: c.raid.driven(self, by)
	if alive() and c.mob == null: bolt()
	elif not alive() and c.mob: c.cowed(0.3); if c.alive() < 3 or c.courage() < 1.0: c.end(2)
func speared() -> void: yelp(); super.speared(); if alive() and state == GRAZE: bolt()
func bolt() -> void: state = FLEE; _calm = 0.0; rig.graze = 0.0; (herd as Clan).bold *= 0.5; say(0.8)
