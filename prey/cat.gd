class_name Cat
extends Prey
## One leopard or cheetah. Rests, walks its rounds, creeps up, sprints, chokes and eats; and slips away when a lion comes.
enum {REST, ROAM, STALK, SPRINT, CHOKE, FEED, CLIMB, UP, DROP}
var mode := REST
static func keys_of(m: int) -> String: return ["rest", "roam", "stalk", "sprint", "choke", "feed", "climb", "up", "drop"][m]
var _run := 0.0
var _off := Vector2.ZERO
func _on_hoof(_at: Vector3, _s: float) -> void: pass      # soft feet
func _enter(m: int, secs := 0.0) -> void: mode = m; _timer = secs; _run = 0.0
func _ready() -> void: super._ready(); rig.graze = 0.0; _off = Vector2.from_angle(randf() * TAU) * randf_range(2.0, 4.5); _enter(UP if kind == "leopard" and Savanna.daylight > 0.5 else REST, randf_range(8.0, 40.0))
func speared() -> void: super.speared(); say(1.0); state = FLEE; _calm = 0.0; aware = 1.5; _enter(ROAM)
func cuffed(by: Lion, harm: float) -> void: super.cuffed(by, harm); if herd.raid: herd.raid.driven(self, by)
func spook(_delay := 0.0) -> void: aware = 1.5
func seize(by: Lion) -> void: super.seize(by); rig.lie = 0.0; rig.perch = false; rig.ground = herd.world.ground; mode = ROAM; (herd as Cats)._lose()
func think(dt: float, lions: Array[Lion]) -> void:
	if state >= HELD: super.think(dt, lions); return
	var c := herd as Cats; var near: Lion = null; var d := INF; var night := kind == "leopard"
	for l in lions: if l.health > 0.0 and l.visible: var r := l.position.distance_to(position); if r < d: d = r; near = l
	if state == FLEE:                                              # a leopard makes for its tree, a cheetah for the horizon
		rig.lie = 0.0; rig.graze = 0.0
		if night and _to_tree() < 60.0 and near != null and _to_tree() < Vector2(near.position.x, near.position.z).distance_to(c.bough.trunk) + 6.0: state = GRAZE; aware = 0.0; _enter(CLIMB, 14.0)
		else: super.think(dt, lions); if state != FLEE: state = GRAZE; aware = 0.0; _enter(ROAM, 0.0)
		return
	if c.raid != null and mode < CHOKE:                            # after people: see Raid
		state = GRAZE; rig.struggle = 0.0; rig.alert = 0.0; c.game = null
		if near and (d < 9.0 or d < 24.0 and near.speed > 4.0): c.raid.driven(self, near)
		if near and c.raid._gone.has(self) and d < 60.0: state = FLEE; _calm = 0.0; aware = 1.5; rig.lie = 0.0; rig.graze = 0.0; say(0.6); return
		var g := c.raid.steer(self, dt); rig.look_at_point = g[2]; rig.graze = g[3]; rig.lie = move_toward(rig.lie, 0.30 if c.raid.stage == Raid.CREEP and g[1] < 4.0 else 0.0, dt); var w: Vector2 = g[0]
		if w.length() > 0.1:
			if _tick % 3 == 0: _steer = herd.steer(self, w)
			w = w.normalized() + _steer
		_move(dt, w, g[1]); _animate(dt); return
	state = GRAZE; _timer -= dt; rig.alert = 0.0; rig.struggle = 0.0; rig.look_at_point = Vector3.INF; rig.graze = 0.0
	var fear := _see(near) if near else 0.0
	aware = minf(aware + dt * lerpf(0.5, 3.0, 1.0 - d / fear), 1.5) if d < fear else maxf(aware - dt * 0.12, 0.0)
	if near and d < fear * 1.4 and mode < SPRINT: rig.look_at_point = near.position + Vector3.UP * 0.7
	if aware >= 1.0 and mode < CLIMB: state = FLEE; _calm = 0.0; c._lose(); if mode >= CHOKE: c.meal = null
	if state == FLEE: _enter(ROAM); say(0.5); return
	if mode >= CLIMB: _in_tree(dt, near, d); return
	var want := Vector2.ZERO; var goal := 0.0; var low := 0.0
	if c.meal != null and mode != CHOKE and mode != FEED: _enter(FEED, 90.0)
	elif c.game != null and mode < STALK: _enter(STALK, 80.0)
	match mode:
		REST:
			low = 1.0; if aware > 0.4: low = 0.0
			if _timer <= 0.0:
				if night and not c.awake_now() and _to_tree() < 130.0: _enter(CLIMB, 90.0)
				else: _goal = c.anchor + _off + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 5.0); _enter(ROAM, 60.0)
		ROAM:
			var v := _goal - p2(); want = v.normalized(); goal = 1.25
			if v.length() < 1.6 or _timer <= 0.0: _enter(REST, randf_range(18.0, 50.0) if not night or c.awake_now() else 1.0)
		STALK:
			var g := c.game
			if g == null: _enter(REST, 12.0)
			else:
				var lead := c.members.find(self) == 0; var at := g.p2() if lead else g.p2() + _off * 3.0; var v := at - p2(); var q := v.length(); var rush := 11.0 if night else 40.0; rig.look_at_point = g.position + Vector3.UP * 0.6
				want = v.normalized(); goal = 4.4 if q > rush + 50.0 else 1.9 if q > rush + 14.0 else 1.05; low = 0.0 if q > rush + 14.0 else 0.30
				if q < rush and lead or g.state == FLEE and q < rush * 1.3 and lead: g.herd.fright = self; g.herd.alarm(self, 0.25); g.spook(); for m: Cat in c.members: m._enter(SPRINT)
				elif g.state == FLEE or _timer <= 0.0: c._lose(); c.hunger = 0.4; _enter(REST, 15.0)
		SPRINT:
			var g := c.game; _run += dt
			if g == null or _run > (13.0 if not night else 5.0): c._lose(); c.hunger = minf(c.hunger, 0.45); _enter(REST, randf_range(25.0, 45.0))      # spent
			else:
				var v := g.p2() + g.fwd() * g.speed * clampf(p2().distance_to(g.p2()) / 24.0, 0.0, 0.6) - p2(); var q := p2().distance_to(g.p2()); want = v.normalized(); goal = float(k.top) * lerpf(1.0, 0.72, smoothstep(8.0, 13.0, _run))
				if q < 14.0: goal = minf(goal, g.speed + 6.0)
				if q < 1.5 and g.alive() and g.state != HELD:
					if randf() < 0.75: g.collapse([-1.0, 1.0].pick_random()); g.life = 0.0; c.meal = g; c.hunger = 0.0; g.herd.fright = null; c.game = null; _enter(CHOKE, 5.0); c.killed.emit(kind, g); for m: Cat in c.members: if m != self: m._enter(FEED, 90.0)
					else: _run += 4.0; speed *= 0.5      # tripped over it and missed
		CHOKE, FEED:
			var g := c.meal
			if g == null or _timer <= 0.0 and mode == FEED: c.hunger = 0.0; c.meal = null; _goal = c.anchor + _off; _enter(ROAM, 40.0)
			else:
				var n := g.rig.point("neck2") if mode == CHOKE else g.nearest(position); var e := Vector2(n.x, n.z) - p2(); var touch := 0.62 + (0.0 if mode == CHOKE else g.rig.half_width * 0.6)
				if e.length() > touch + 0.3: want = e.normalized(); goal = clampf(e.length() * 1.5, 0.8, 5.0)
				else: want = e.normalized() * 0.02; low = 0.55; rig.graze = 1.0; if mode == FEED: g.meat = maxf(g.meat - dt * 0.006, 0.0); if g.meat < 0.12: _timer = 0.0
				if mode == CHOKE and _timer <= 0.0: _enter(FEED, 90.0)
				if _tick % 20 == 0 and _robbed(g): c.meal = null; _goal = p2() + (p2() - g.p2()).normalized() * 30.0; _enter(ROAM, 40.0); say()
	rig.lie = low
	if want.length() > 0.1:
		if _tick % 3 == 0: _steer = herd.steer(self, want)
		want = want.normalized() + _steer * (0.5 if mode == SPRINT else 1.0)
	_move(dt, want, goal); _animate(dt)
## Hyenas take what they like from a cheetah.
func _robbed(g: Prey) -> bool:
	for h: Herd in get_tree().get_nodes_in_group("herds"):
		if h is Clan and not h.asleep and h.members.any(func(m: Prey) -> bool: return m.alive() and m.p2().distance_to(g.p2()) < 13.0): return true
	return false
func _to_tree() -> float: var b: Dictionary = (herd as Cats).bough; return p2().distance_to(b.trunk) if not b.is_empty() else INF
func _in_tree(dt: float, near: Lion, d: float) -> void:
	var b: Dictionary = (herd as Cats).bough; var at: Vector3 = b.at
	match mode:
		CLIMB:
			var v: Vector2 = b.trunk - p2()
			if v.length() > 1.15 and _run <= 0.0:
				rig.lie = 0.0; if _tick % 3 == 0: _steer = herd.steer(self, v) * clampf((v.length() - 2.0) / 4.0, 0.0, 1.0)
				_move(dt, v.normalized() + _steer, (float(k.top) * 0.9 if near and d < 60.0 else 1.6) if v.length() > 2.5 else 3.0); _animate(dt); return
			if _run <= 0.0: _from = position; _turn = heading
			_run += dt / 1.25; _step(dt, _from, at, _run); if _run >= 1.0: _enter(UP, randf_range(60.0, 160.0))
		UP:
			position = at; heading = b.yaw; rotation = Vector3(0, heading, 0); speed = 0.0; rig.ground = func(_x: float, _z: float) -> float: return at.y
			if not rig.perch: rig.perch = true; rig.reset_pose()
			rig.air = -1.0; rig.lie = 1.0; rig.speed = 0.0; if near and d < 30.0: rig.look_at_point = near.position + Vector3.UP * 0.6
			_animate(dt); if (herd as Cats).awake_now() and _timer <= 0.0 and d > 40.0: _from = at; _turn = heading; rig.perch = false; _enter(DROP)
		DROP:
			var out := Vector2(b.trunk.x, b.trunk.y) - Vector2(sin(b.yaw), cos(b.yaw)) * 3.4; _run += dt / 0.8; _step(dt, _from, Vector3(out.x, herd.world.ground(out.x, out.y), out.y), _run)
			if _run >= 1.0: rig.ground = herd.world.ground; rig.reset_pose(); _goal = p2() + fwd() * 12.0; _enter(ROAM, 30.0)
var _from := Vector3.ZERO; var _turn := 0.0
func _step(dt: float, a: Vector3, b: Vector3, t: float) -> void:
	t = clampf(t, 0.0, 1.0); var e := t * t * (3.0 - 2.0 * t); var up := b.y > a.y; var yaw: float = (herd as Cats).bough.yaw
	var side := smoothstep(0.35, 1.0, e) if up else smoothstep(0.0, 0.7, e); var p := a.lerp(b, side); p.y = lerpf(a.y, b.y, smoothstep(0.0, 0.8, e) if up else e * e) + sin(PI * t) * 0.25; position = p
	heading = lerp_angle(_turn, yaw, smoothstep(0.6, 1.0, t)); rotation = Vector3(sin(PI * minf(t * 1.15, 1.0)) * (1.15 if up else -0.8), heading, 0); rig.air = clampf(t, 0.05, 0.95); rig.lie = 0.0; rig.ground = func(_x: float, _z: float) -> float: return p.y
	rig.speed = 4.0; rig.update_rig(dt); if t >= 1.0: rotation.x = 0.0; rig.air = -1.0
