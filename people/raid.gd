class_name Raid
extends RefCounted
## Hyenas, or a leopard, go for people: the campers or the village. They creep up and wait until they dare: by night, in numbers, and best of all when somebody is on
## his own or runs. A group that stands close together keeps a small clan off. Whoever they pull down they kill and eat, unless spears, a lion's roar, his
## rush or his paw send them off in time.
## The place it happens to answers: raid_ready(), raid_on(), raid_people(), raid_open(person), raid_caught(person), raid_killed(person). A person is a
## Dictionary with p, pace, down and, once it is too late, dead.
enum {CREEP, ATTACK}
const LONGEST := 85.0
var place: Object; var herd: Herd; var at: Vector2
var ring := 34.0; var near := 6.0         # how far out they wait, and how close they come when there is nobody to chase
var stage := CREEP; var t := 0.0; var over := false
var by_lion := 0; var by_spear := 0; var tugged := 0
var _gone := {}; var _aim := {}; var killed := 0; var _torn := {}; var _fed := 0.0; var _base := 0.0
static func on(h: Herd, where: Object, centre: Vector2, wait: float, close: float) -> Raid:
	var r := Raid.new(); r.place = where; r.herd = h; r.at = centre; r.ring = wait; r.near = close; r._base = (h.centre - centre).angle(); h.raid = r; h.lazy = 1
	for m in h.members: if m is Hyena: m.dash = false; m.shy = 0.0
	return r
## They come across people on their way: no long wait in the grass, a few steps closer and then in.
static func meet(h: Herd, where: Object, centre: Vector2) -> Raid: var r := on(h, where, centre, 24.0, 5.0); r.t = 34.0; return r
## Who could do it now: the nearest clan with nothing else in mind, or now and then the leopard.
static func pick(tree: SceneTree, centre: Vector2, reach: float, cats: bool) -> Herd:
	var best: Herd = null; var bd := reach
	for h: Herd in tree.get_nodes_in_group("herds"):
		if h.asleep or h.raid != null: continue
		var d := h.centre.distance_to(centre)
		if h is Clan and h.mob == null and h.quarry == null and h.alive() >= 3 and h.members.all(func(m: Prey) -> bool: return m.state == Prey.GRAZE or m.state == Prey.DEAD): if d < bd: bd = d; best = h
		if cats and h.kind == "leopard" and d < reach and (h as Cats).meal == null and (h as Cats).awake_now() and h.members.any(func(m: Cat) -> bool: return m.state == Prey.GRAZE and m.mode <= Cat.STALK) and randf() < 0.4: return h
	return best
## A sleeping clan from further away has come over in the night, on the side he is not looking at.
static func fetch(tree: SceneTree, centre: Vector2, reach: float, out: float, l: Lion) -> Herd:
	var near := pick(tree, centre, 260.0, false); if near: return near
	var best: Clan = null; var bd := reach; for h: Herd in tree.get_nodes_in_group("herds"): if h is Clan and h.asleep and h.alive() >= 3 and h.centre.distance_to(centre) < bd: bd = h.centre.distance_to(centre); best = h
	if best == null: return null
	var a := (centre - Vector2(l.position.x, l.position.z)).angle()
	for i in 24:
		var p := centre + Vector2.from_angle(a + randf_range(-1.3, 1.3)) * (out + randf() * 25.0); if not Savanna.inside(p, 40.0) or Savanna.pool_dist(p) < 22.0 or best.on_screen(Vector3(p.x, best.world.ground(p.x, p.y), p.y)): continue
		best.centre = p; best.anchor = p; best._stay = 90.0
		for m in best.members: var q := best.unblock(null, p + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 7.0)); m.position = Vector3(q.x, best.world.ground(q.x, q.y), q.y)
		best.wake(); return best
	return null
func left() -> Array[Prey]: return herd.members.filter(func(m: Prey) -> bool: return m.alive() and not _gone.has(m))
func nearest(p: Vector2) -> Prey:
	var b: Prey = null; for m in left(): if b == null or m.p2().distance_squared_to(p) < b.p2().distance_squared_to(p): b = m
	return b
## This one has had enough: a lion came at it, or a spear hit.
func driven(m: Prey, by: Lion) -> void:
	if _gone.has(m): return
	_gone[m] = true; _aim.erase(m); if by == null: by_spear += 1
	elif by.side == 0: by_lion += 1
func clear() -> void:
	if not is_instance_valid(herd): return
	herd.raid = null; herd.anchor = at + (herd.centre - at).normalized() * 130.0; herd._stay = 60.0; if herd is Clan: herd.give_up(120.0)
	if herd is Cats: (herd as Cats)._lose(); (herd as Cats).hunger = 0.3
func step(dt: float) -> void:
	t += dt
	if not is_instance_valid(herd) or herd.asleep or herd.raid != self: over = true; return
	for m in herd.members: if not m.alive() and not _gone.has(m): driven(m, _killer(m))
	var l := left(); if l.is_empty(): over = true; return
	if stage == ATTACK: if t > (LONGEST if killed == 0 else _fed + 75.0): over = true
	if stage == ATTACK: return
	if t > 150.0: over = true
	elif place.raid_ready() and (t > 45.0 or t > 8.0 and l.all(func(m: Prey) -> bool: return m.p2().distance_to(at) < ring + 12.0)) and dares(l.size()): stage = ATTACK; t = 0.0; place.raid_on()
## Is there anyone they would go for? They count: themselves, and those who stand together. The longer they stand there, the bolder they get.
func dares(many: int) -> bool:
	var all: Array = place.raid_people(); if all.is_empty(): return true
	var power := many * lerpf(1.0, 0.62, Savanna.daylight) * (1.0 if herd is Clan else 4.5); return all.any(func(f: Dictionary) -> bool: return power > lerpf(1.15, 0.5, smoothstep(40.0, 85.0, t)) * _beside(f, all))
func _beside(f: Dictionary, all: Array) -> int: return 0 if float(f.pace) > 3.0 or f.down else all.filter(func(o: Dictionary) -> bool: return not o.down and (o.p as Vector2).distance_to(f.p) < 6.0).size()
func _killer(m: Prey) -> Lion:
	for q in herd.lions: if q.side == 0 and q.position.distance_to(m.position) < 7.0: return q
	return null
## Where this one goes now, how fast, what it looks at, and how low its head is.
func steer(m: Prey, dt: float) -> Array:
	var p := m.p2(); var v := p - at; var d := maxf(v.length(), 0.1); var out := v / d; var eye := Vector3(at.x, m.position.y + 1.0, at.y)
	if _gone.has(m): return [out, 7.5 if d < 100.0 else 0.0, m.position + Vector3(out.x, 0.5, out.y) * 9.0, 0.0]
	var i := herd.members.find(m); var n := herd.members.size()
	if stage == CREEP:
		var spot := at + Vector2.from_angle(_base + (i - (n - 1) * 0.5) * 0.38) * (ring + (i % 2) * 4.0); var q := spot - p; var gap := q.length()
		return [q / maxf(gap, 0.1), (7.0 if gap > 45.0 else 3.0 if gap > 14.0 else 1.3) if gap > 1.6 else 0.0, eye, 0.0]
	var who: Dictionary = _aim.get(m, {}); if not who.is_empty() and not place.raid_open(who): who = {}; _aim.erase(m)
	if who.is_empty():
		var bs := 62.0
		for f: Dictionary in place.raid_people():
			var lying: bool = f.down; var s: float = p.distance_to(f.p) + (1.5 if lying else 9.0) * _aim.values().filter(func(o: Dictionary) -> bool: return o.id == f.id).size() + 4.0 * _beside(f, place.raid_people()) - (30.0 if f.get("dead", false) else 14.0 if lying else 5.0 if float(f.pace) > 3.0 else 0.0); if s < bs: bs = s; who = f
		if not who.is_empty(): _aim[m] = who
	if who.is_empty():                                         # everybody is behind something: round and round, sniffing
		var a := out.angle() + (0.5 if i % 2 else -0.5); var q := at + Vector2.from_angle(a) * (near + (i % 3) * 1.6) - p; return [q.normalized(), 5.5 if d > near + 8.0 else 2.2, eye, 0.3 if sin(t * 0.8 + i * 2.0) > 0.4 else 0.0]
	var to: Vector2 = who.p - p; var l := to.length(); var face := Vector3(who.p.x, m.position.y + (0.3 if who.down else 1.1), who.p.y)
	if who.down:
		if l > 1.35: return [to / l, 4.0, face, 0.0]
		if not who.get("dead", false):                         # all of them at once, until he lies still
			_torn[who.id] = float(_torn.get(who.id, 0.0)) + dt * (1.0 if m is Hyena else 3.0); if _torn[who.id] > 13.0: killed += 1; _fed = t; place.raid_killed(who); _aim.clear()      # and then they all come to eat
		return [to * 0.02, 0.0, face, (0.95 if who.get("dead", false) else 0.55) + 0.05 * sin(t * 9.0 + i)]
	if l < 1.5: tugged += 1; place.raid_caught(who)
	return [to / maxf(l, 0.1), maxf(float(who.pace) + 1.1, 5.0) if m is Hyena else 9.5 if l < 14.0 else 4.5, face, 0.0]
