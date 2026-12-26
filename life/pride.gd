class_name Pride
extends RefCounted
## A group of lions that is not yours: a pride on its own land, or strange males looking for one.
## Far away it is only a roster and a point on the map; close by it gets bodies.
enum {CALM, WARN, ADVANCE, FIGHT, LEAVE}
var id := 1
var name := ""
var centre := Vector2.ZERO
var radius := 170.0
var nomads := false
var yours := false                # you drove out its males
var met := false
var seen := false                 # you have met them face to face: before that nobody tells you how many or how strong they are
var duel := false                 # the old male of the first morning: he comes for you
var park := true                  # inside the park, or in the wild land beyond the river
var rank := 1                     # how hard its land is to win, 1 the easiest
var scent := 1.0                  # yours: how fresh your family's scent is there
var kin := ""                     # a daughter of yours who lives there
var shaken := false               # driven back once by a lioness: a daughter could settle here
var cards: Array = []             # {male, age, hp, name}
var at := Vector2.ZERO            # where the group is
var goal := Vector2.ZERO
var moving := false
var mood := CALM
var t := 0.0
var doubt := 0.0                  # how much your roaring has shaken them
var cowed := 0.0                  # days they keep out of your way
var claim := 0.0                  # nomads: how far they have made your land theirs
var bodies: Array[Rival] = []
var land: Prides
var _wait := 0.0
var _posture := 0.0; var _far := 0.0

func might() -> float:
	var s := 0.0
	if bodies.size(): for b in bodies: s += b.might()
	else: for c in cards: if c.hp > 0.42: s += (1.0 if c.male else 0.6) * Life.vigour_at(c.age) * float(not aside(c)) * (1.0 + 0.16 * float(Genes.read(c.get("genes")).build)) * lerpf(0.4, 1.0, c.hp)
	return s
func males() -> int: return cards.filter(func(c: Dictionary) -> bool: return c.male and c.hp > 0.0 and not c.get("out", false)).size()
## When a strange male fights theirs, the lionesses keep clear and wait to see who wins.
func aside(c: Dictionary) -> bool: return c.get("out", false) or not c.male and not nomads and land.life.male
func nearest_foe(p: Vector3) -> Lion:
	var best: Lion = null; var bd := INF; if Lion.away: return null
	for l in land.ours(): if l.position.distance_to(p) < bd: bd = l.position.distance_to(p); best = l
	return best
## Males go for the male and for cubs; lionesses mostly for the lioness.
func pick_target(r: Rival) -> Lion:
	var best: Lion = null; var bd := INF
	for l in land.ours():
		var d := l.position.distance_to(r.me.position); if d > 60.0: continue
		if l.male != r.card.male: d += 7.0
		if d < bd: bd = d; best = l
	if r.card.male and nomads:
		for l in land.cub_bodies():
			var d := l.position.distance_to(r.me.position); if d > (11.0 if l.pose == 2 else 34.0): continue
			if d + 4.0 < bd: bd = d + 4.0; best = l
	return best
func way_out(p: Vector2) -> Vector2:
	var y := Vector2(land.lion.position.x, land.lion.position.z)
	if nomads: return p + ((p - y).normalized() + (p - Prides.HOME).normalized() * 0.7).normalized() * 40.0
	var back := centre + (centre - y).normalized() * radius * 0.5
	return back if p.distance_to(back) > 12.0 else p + (p - y).normalized() * 30.0
## Males do not leave their own land for a roar or a look: they must be beaten.
func stands() -> bool: return not nomads and not yours and males() > 0
func _turn_to(m: int) -> void: mood = m; t = 0.0; _posture = 0.0
## Counts the odds as lions do: how many of each, on whose land, and who sounds surer.
func edge() -> float:
	var ys := maxf(land.our_might(Vector3(at.x, 0, at.y)), 0.05); var here := 1.25 if not nomads else lerpf(1.15, 0.8, land.hold)
	return might() / ys * here * (1.0 - 0.6 * clampf(doubt, 0.0, 1.0))
func step(dt: float, days: float) -> void:
	var sec := maxf(days * 900.0, dt); t += dt; doubt = maxf(doubt - dt / 160.0, 0.0); cowed = maxf(cowed - days, 0.0)
	if bodies.size():
		var c := Vector2.ZERO; var n := 0
		for b in bodies: if b.me.health > 0.0 and not (b.broken() and mood == FIGHT): c += b._p(b.me); n += 1
		if n and mood != CALM: at = c / n
	else:
		for c in cards: c.hp = minf(c.hp + days / 3.0, 1.0)
		if mood != CALM and mood != LEAVE: _turn_to(CALM)
	if mood == CALM: _wander(sec)
	if bodies.is_empty():
		if mood == LEAVE: at += (way_out(at) - at).normalized() * 3.0 * dt; if t > 25.0: _turn_to(CALM)
		return
	var foe := nearest_foe(Vector3(at.x, land.lion.position.y, at.y)); if foe == null: return
	var fp := Vector2(foe.position.x, foe.position.z); var d := INF
	for b in bodies: if b.me.health > 0.0: d = minf(d, b.me.position.distance_to(foe.position))
	var off_land := not nomads and fp.distance_to(centre) > radius + (140.0 if duel else 25.0)
	match mood:
		CALM:
			var see := 30.0 if foe.rig.stalk > 0.5 else 48.0 if foe.pose == 2 else 80.0
			if yours and not nomads: return
			if duel: see = 130.0
			if d < 9.0 and not off_land or d < see and not off_land:
				met = true; land.meet(self); doubt = 0.0; _turn_to(LEAVE if cowed > 0.0 and edge() < 1.6 else WARN)
		WARN:
			if off_land or d > 115.0: _back_off()
			elif d < 5.0: _attack()
			elif t > 5.0:
				var e := edge()
				if e < 0.72 and not stands(): _give_way()
				elif e > 1.05 and t > 7.0 or t > (9.0 if stands() else 20.0): _turn_to(ADVANCE)
		ADVANCE:
			if off_land or d > 100.0: _back_off(); return
			if edge() < 0.72 and not stands(): _give_way(); return
			if d < 16.0: _posture += dt
			if d < 4.5 or _posture > 7.0: _attack()
		FIGHT:
			_far = _far + dt if d > 38.0 else 0.0
			if _far > 4.0 or off_land and d > 12.0: _back_off(); return
			var fit := bodies.filter(func(b: Rival) -> bool: return b.card.male and b.might() > 0.0).size(); var had := males()
			if might() <= 0.0 or had > 0 and fit == 0 or t > 4.0 and edge() < 0.38 and not stands(): _give_way()
		LEAVE:
			if d > 120.0 or t > 40.0: _turn_to(CALM); if nomads: land.driven_off(self)
func _attack() -> void: _far = 0.0; _turn_to(FIGHT); land.fighting(self)
func _back_off() -> void: _turn_to(CALM); goal = centre; moving = true; land.let_go(self)
func _give_way() -> void: cowed = 1.5; _turn_to(LEAVE); land.beaten(self)
## Resting by day, walking the land at night; strangers head for your den.
func _wander(sec: float) -> void:
	if at.distance_to(goal) > 2.0 and (moving or nomads): moving = true; at = at.move_toward(goal, (1.1 if nomads else 0.8) * sec); return
	moving = false; _wait -= sec
	if nomads: return
	if _wait <= 0.0:
		_wait = randf_range(120.0, 420.0) if Savanna.daylight > 0.5 else randf_range(15.0, 90.0)
		for i in 12: goal = centre + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius * (0.45 if Savanna.daylight > 0.5 else 0.95); if Savanna.pool_dist(goal) > 25.0 and Savanna.inside(goal, 40.0) and goal.distance_to(Prides.HOME) > Prides.REACH: break
		moving = true
func heard(p: Vector3, strength: float) -> void:
	var here := Vector2(p.x, p.z); var d := here.distance_to(at)
	if d > 330.0: return
	if mood in [WARN, ADVANCE] or nomads: doubt += 0.45 * strength * (1.0 if d < 150.0 else 0.6)
	if nomads and mood == CALM and edge() < 0.72: _give_way()                       # they think better of it before you ever see them
	elif not nomads and not yours and mood == CALM and here.distance_to(centre) < radius and (cowed <= 0.0 or stands()): goal = here + (at - here).limit_length(30.0); moving = true
func to_dict() -> Dictionary: return {id = id, name = name, x = at.x, y = at.y, cx = centre.x, cy = centre.y, r = radius, nomads = nomads, yours = yours, met = met, seen = seen, duel = duel, cards = cards, cowed = cowed, claim = claim, park = park, rank = rank, scent = scent, kin = kin, shaken = shaken}
static func from_dict(d: Dictionary, l: Prides) -> Pride:
	var p := Pride.new(); p.land = l; p.id = int(d.id); p.name = d.name; p.at = Vector2(d.x, d.y); p.goal = p.at; p.centre = Vector2(d.cx, d.cy); p.radius = d.r; p.nomads = d.nomads; p.yours = d.yours; p.met = d.met; p.seen = d.get("seen", d.met); p.duel = d.get("duel", false); p.cards = d.cards.filter(func(c: Dictionary) -> bool: return c.hp > 0.0); p.cowed = d.cowed; p.claim = d.claim; p.park = d.get("park", true); p.rank = int(d.get("rank", 1)); p.scent = d.get("scent", 1.0); p.kin = d.get("kin", ""); p.shaken = d.get("shaken", false)
	if p.nomads: p.goal = Prides.GATE
	if p.yours: p.cards = p.cards.filter(func(c: Dictionary) -> bool: return not c.male)
	for c in p.cards: if not (c.get("genes") is Dictionary and (c.genes.has("kind") or c.genes.has("black"))): var g := Genes.wild(); g.build = Genes.read(c.get("genes")).build; c.genes = g      # from before lions came in many colours
	for c in p.cards: c.genes = Genes.read(c.genes); if not c.has("scars"): c.scars = Scars.wild(c.age, c.male)
	return p
