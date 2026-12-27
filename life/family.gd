class_name Family
extends Node
## What the pride does together: they answer each other's roars, press their heads together, and do what he tells them.
const NEAR := 30.0                # who can come over for a cuddle
var lion: Lion
var mate: Mate
var sister: Mate
var life: Life
var realm: Realm
var prides: Prides
var herds: Array[Herd] = []
signal note(text: String)

func _ready() -> void:
	add_to_group("kin"); process_physics_priority = -3      # after their own minds, before their legs
	life.skipped.connect(func(_m: int, _c: Array[String]) -> void: _fresh()); life.passed_on.connect(_fresh)
func _fresh() -> void:
	part(); _due.clear(); if realm: for a in realm.allies: a.wait = false
## The minds of all who belong to him: the grown first, then the cubs.
func kin() -> Array:
	var a: Array = [mate, sister].filter(func(m: Mate) -> bool: return m != null and not m.gone and m.me.health > 0.0)
	if realm: a.append_array(realm.brothers())
	a.append_array(life.cubs.filter(func(c: Cub) -> bool: return is_instance_valid(c.me) and not c.gone and c.me.health > 0.0)); return a
static func called(q: Node) -> String: return q.me.get_meta("called", "She") if q is Mate else q.called
func far(q: Node) -> float: return q.me.position.distance_to(lion.position)
func hear(whom: Node = null, reach := Life.HEARD) -> Array: return kin().filter(func(q: Node) -> bool: return (whom == null or q == whom) and far(q) < reach)
## "Nala, Zuri and 2 cubs"
static func names(l: Array) -> String:
	var a := []; var small := l.filter(func(q: Node) -> bool: return q is Cub); for q in l: if not q is Cub or small.size() == 1: a.append(called(q))
	if small.size() > 1: a.append("%d cubs" % small.size())
	return "" if a.is_empty() else a[0] if a.size() == 1 else ", ".join(a.slice(0, -1)) + " and " + a[-1]
static func does(l: Array, one: String, many: String) -> String: return names(l) + " " + (one if l.size() == 1 else many)

# ---------------------------------------------------------------- roaring
var _due: Array = []              # [who, seconds until then, the whole bout or only one]
var _still := {}                  # who has just roared, and for how long he has had enough
var _own := 60.0; var _play := 25.0; var _all := false
func _hunting() -> bool: return lion.rig.stalk > 0.5 or lion.lock != null and lion.lock.alive() or lion.hunt.state in [Hunt.HOLD, Hunt.FINISH] or [mate, sister].any(func(m: Mate) -> bool: return m != null and not m.gone and m.mode in [Mate.FLANK, Mate.READY, Mate.CHASE])
## Somebody roars. The grown ones answer first, one after another, and then the cubs try it too.
func roared(l: Lion, still: bool) -> void:
	var from: Node = null; for q in kin(): if q.me == l: from = q
	if l != lion and (from == null or from.has_meta("answers")): return
	var wait := randf_range(1.6, 2.8) if not still else randf_range(3.2, 5.0)
	for q in kin():
		if q == from or _still.get(q, 0.0) > 0.0 and not _all: continue
		var d: float = q.me.position.distance_to(l.position); var small: bool = q is Cub and q.age < Lion.GROWN
		if d > (70.0 if small else 320.0) or not _all and randf() > (0.7 if small else 0.85) * (1.0 if l == lion else 0.55): continue
		_due.append([q, wait + (2.2 if small else 0.0), still and not small]); wait += randf_range(0.7, 1.9)
	_all = false
func _can_roar(q: Variant) -> bool:
	if not is_instance_valid(q) or not is_instance_valid(q.me) or q.me.health <= 0.0 or q.get("gone") or q.me.rig.is_roaring() or q.me.hunt.state != Hunt.NONE or q.me.cuddle != null or q.me.speed > 6.0: return false
	if q is Mate and (q.mode in [Mate.FLANK, Mate.READY, Mate.CHASE] or q.court): return false
	return not (q is Cub and (q.threat > 0.0 or q.order == Cub.WAIT))
func _voice(q: Node, still: bool, answers := true) -> void:
	if answers: q.set_meta("answers", true)
	q.me._roar_now(still and q.me.speed < 0.4); if q.has_meta("answers"): q.remove_meta("answers")
	_still[q] = 14.0 if still else 8.0
func _chorus(dt: float) -> void:
	for q in _still.keys(): _still[q] -= dt; if _still[q] <= 0.0 or not is_instance_valid(q): _still.erase(q)
	for a in _due.duplicate():
		a[1] -= dt; if a[1] <= 0.0: _due.erase(a); if _can_roar(a[0]): _voice(a[0], a[2])
	_own -= dt; _play -= dt; if Lion.away or life.over or life.leaping or life.together >= 0.0: return
	if _own <= 0.0:                                            # at dusk, at night and before dawn they let the plain know whose it is
		_own = randf_range(110.0, 230.0) if Savanna.daylight < 0.6 else randf_range(320.0, 600.0)
		if not _hunting() and _due.is_empty() and not (prides and prides.hostile()):
			var l := kin().filter(func(q: Node) -> bool: return not (q is Cub and q.age < Lion.GROWN) and far(q) < 280.0 and q.me.speed < 0.6 and _can_roar(q) and not _prey_by(q.me))
			if l.size(): _voice(l.pick_random(), true, false)
	if _play <= 0.0:                                           # a cub practises, on nobody in particular
		_play = randf_range(40.0, 100.0); if _hunting(): return
		var l := kin().filter(func(q: Node) -> bool: return q is Cub and q.age < Lion.GROWN and far(q) < 45.0 and _can_roar(q)); if l.size(): _voice(l.pick_random(), false, false)
func _prey_by(l: Lion) -> bool: return herds.any(func(h: Herd) -> bool: return not h.asleep and h.alive() > 0 and h.centre.distance_to(Vector2(l.position.x, l.position.z)) < 75.0)

# ---------------------------------------------------------------- a cuddle
var close: Array = []             # who is with him now
var _queue: Array = []            # who comes next
var _t := 0.0; var _rubbed := 0.0; var _hum := 0.0; var _good := -1000.0; var _still_for := 0.0; var _down := false
func cuddling() -> bool: return not close.is_empty()
func danger() -> bool: return prides != null and prides.hostile() != null or Clan.mobbing(lion) != null or lion._stagger > 0.0 or Time.get_ticks_msec() - lion.foe_at < 5000
func embrace(whom: Node = null) -> void:
	var no := why("cuddle", whom); if no != "": note.emit(no); return
	part(); var l := hear(whom, NEAR); l.sort_custom(func(a: Node, b: Node) -> bool: return far(a) < far(b)); _t = 0.0; _still_for = 0.0; lion.lock = null; _down = lion.pose == 2
	if _down: close = l.slice(0, 6); _queue = []
	else: close = [l[0]]; _queue = l.slice(1, 5)
	note.emit("They all lie down close to you" if _down and close.size() > 1 else "%s comes to you" % called(l[0]))
func part() -> void:
	for q in close: _let(q)
	close.clear(); _queue.clear(); lion.cuddle = null; _rubbed = 0.0
func _let(q: Variant) -> void: if is_instance_valid(q) and is_instance_valid(q.me): q.me.cuddle = null
func _embrace(dt: float) -> void:
	if close.is_empty(): return
	_t += dt; _hum -= dt; close = close.filter(func(q: Variant) -> bool: return is_instance_valid(q) and is_instance_valid(q.me) and q.me.health > 0.0 and not q.get("gone") and not (q is Cub and q.threat > 0.0))
	if close.is_empty() or life.over or life.together >= 0.0 or Lion.away or lion.hunt.state != Hunt.NONE or danger(): part(); return
	var touching := close.any(func(q: Node) -> bool: return q.me.cuddle != null)
	if lion.speed > 0.7 and touching or lion.speed > 5.0 or not touching and _t > 25.0: part(); return
	if _down != (lion.pose == 2):                              # he lay down, or got up: everybody finds a new place
		var all := close + _queue; part(); if not _down: _down = true; close = all.filter(func(q: Variant) -> bool: return is_instance_valid(q)).slice(0, 6); _t = 0.0
		return
	var l := 0; for q in close:
		if q.me.hunt.state != Hunt.NONE: q.me.hunt.let_go(); q.me.hunt.state = Hunt.NONE
		q.me.greet = Vector3.ZERO
		if _down: _lie_by(q, l, dt); l += 1
		else: _stand_by(q, dt)
	if close.is_empty(): return
	var with: Node = null; for q in close: if q.me.cuddle != null and (with == null or q.me == lion.cuddle): with = q
	if _down and close.size() > 1 and with != null: with = close.filter(func(q: Node) -> bool: return q.me.cuddle != null)[int(_t / 9.0) % close.filter(func(q: Node) -> bool: return q.me.cuddle != null).size()]
	lion.cuddle = with.me if with else null
	if with and _hum <= 0.0: _hum = randf_range(2.2, 4.5); ([lion] + close.map(func(q: Node) -> Lion: return q.me)).pick_random().purr()
	if with and _t > 4.0 and _good < life.day.days - 0.2: _good = life.day.days; lion.stamina = 1.0; life.health = minf(life.health + 0.03, 1.0); for q in close: q.me.health = minf(q.me.health + 0.04, 1.0)      # it does them good
## Towards him, and round his front.
func _stand_by(q: Node, dt: float) -> void:
	var me: Lion = q.me; var v := Vector2(lion.position.x - me.position.x, lion.position.z - me.position.z); var want := _reach(me); me.pose = 0
	if me.cuddle == null:
		me.auto = {x = 0.0, y = 0.0, look = (lion.rig.head_position() - me.position - Vector3.UP * 0.8 * me.size).normalized()}
		if v.length() > want + 0.12: _walk(q, v, v.length() - want); return
		me.cuddle = lion; _rubbed = 0.0
	me.auto = {x = 0.0, y = 0.0}; var off := v.length() - want; me.global_position += Vector3(v.x, 0, v.y).normalized() * clampf(off, -0.5, 0.5) * minf(dt * 2.0, 1.0)      # the last few centimetres
	_rubbed += dt
	if _rubbed > (9.0 if _queue.is_empty() else 6.0):
		_let(q); close.erase(q); lion.cuddle = null; _t = 0.0
		while _queue.size() and close.is_empty(): var n: Variant = _queue.pop_front(); if is_instance_valid(n) and is_instance_valid(n.me) and far(n) < NEAR + 10.0: close = [n]
func _reach(l: Lion) -> float: return (0.76 * lion.size + 0.72 * l.size) if l.size > lion.size * 0.8 else 0.80 * lion.size + 0.92 * l.size
## Beside him, flank against flank; the small ones at his chest, between the big ones.
func _lie_by(q: Node, i: int, dt: float) -> void:
	var me: Lion = q.me; var b := lion.global_basis; var big := close.filter(func(o: Node) -> bool: return o.me.size > lion.size * 0.72); var small := me.size <= lion.size * 0.72; var k: int = close.filter(func(o: Node) -> bool: return (o.me.size <= lion.size * 0.72) == small).find(q); var side := 1.0 if (k + int(small)) % 2 == 0 else -1.0
	var w := 0.30 * (lion.size + me.size); var spot := lion.position + (b.x * side * (w + floorf(k / 2.0) * 0.62) + b.z * (0.22 + 0.1 * k) if not small else b.x * side * (0.16 + 0.26 * me.size + floorf(k / 2.0) * 0.45 * me.size) - b.z * (1.02 + 0.22 * me.size)); var v := Vector2(spot.x - me.position.x, spot.z - me.position.z)
	if big.size() > 0 and i < 0: return
	if me.cuddle == null:
		var f := Vector2(-b.z.x, -b.z.z); var at := Vector2(me.position.x - lion.position.x, me.position.z - lion.position.z); me.pose = 0; me.auto = {x = 0.0, y = 0.0, look = -me.global_basis.z}
		if small: f = f.rotated(PI)                            # the cubs come from in front and turn round
		var run := v - f * 1.1; var lined := v.normalized().dot(f) > 0.8 or v.length() < 0.35
		if v.length() > 0.22 and not (_t > 14.0 and v.length() < 1.2):
			var go := v if lined else run; if not lined and at.dot(f) > 0.3 and absf(at.dot(Vector2(b.x.x, b.x.z))) < 0.9 * lion.size: go = Vector2(b.x.x, b.x.z) * side      # not over him
			_walk(q, go, maxf(v.length(), 0.6)); return
		me.cuddle = lion; me.speed = 0.0
	me.auto = {x = 0.0, y = 0.0}; me.pose = 2; var turn := lion.heading if not small else lion.heading + side * 0.9; me.heading = lerp_angle(me.heading, turn, 1.0 - exp(-1.8 * dt)); me.rotation.y = me.heading; me.global_position += Vector3(v.x, 0, v.y).limit_length(0.5) * minf(dt * 1.6, 1.0)
func _walk(q: Node, v: Vector2, left: float) -> void:
	var gait := "run" if left > 16.0 and q is Cub else "trot" if left > 5.0 else "walk"; var how := clampf(left * 1.1, 0.35, 1.0)
	if left < 2.5: var w := v.normalized(); q.me.jogging = false; q.me.auto = {x = 0.0, y = -how, yaw = atan2(-w.x, -w.y), look = q.me.auto.look}; return
	if q is Mate: q._go(v, gait, how)
	else: q._go(Vector2(q.me.position.x, q.me.position.z) + v, gait, how)

# ---------------------------------------------------------------- what he can tell them
## Why this cannot be done now, or nothing.
func why(what: String, whom: Node = null) -> String:
	if what != "roar" and kin().is_empty(): return "You are alone"
	match what:
		"attack":
			var l := hear(whom).filter(func(q: Node) -> bool: return not q is Cub); if l.is_empty(): return "Cubs do not hunt on command" if whom is Cub else "Nobody near enough to help you"
			if l.all(func(q: Node) -> bool: return q is Mate and (q.duty or q.mode == Mate.NURSE)): return "She will not leave the little ones now"
			if not l.any(func(q: Node) -> bool: return q is Mate) and _foes().is_empty() and (lion.lock == null or not lion.lock.alive()) and not (prides and prides.hostile()): return "Choose an animal first (Tab)"
		"follow", "stay":
			if hear(whom).is_empty(): return "Nobody can hear you" if whom == null else "%s is too far away to hear" % called(whom)
		"cubs":
			if life.cubs.is_empty(): return "You have no cubs yet"
			if life.cubs.all(func(c: Cub) -> bool: return c.age < Cub.FIRST_WALK): return "They are too small to leave the den"
			if not life.cubs.any(func(c: Cub) -> bool: return far(c) < Life.HEARD): return "The cubs are too far away to hear"
		"cuddle":
			if danger(): return "Not while you are in danger"
			if lion.hunt.state != Hunt.NONE: return "Finish what you are doing first"
			if Crocodile.wet(life.world, lion.position): return "Not in the water"
			if hear(whom, NEAR).is_empty(): return "Nobody is close to you. Tell them to follow first" if whom == null else "%s is not close to you" % called(whom)
		"roar": if lion.hunt.state in [Hunt.HOLD, Hunt.FINISH]: return "Your mouth is full"
	return ""
func cubs_out() -> bool: return life.cubs.any(func(c: Cub) -> bool: return c.order == Cub.WITH_HIM and far(c) < Life.HEARD)
## In a few words, what would happen.
func means(what: String, whom: Node = null) -> String:
	var no := why(what, whom); if no != "": return no
	match what:
		"attack":
			if prides and prides.hostile(): return "Fight the strange lions together"
			if _foes().size(): return "Drive off the hyenas"
			return "Hunt the %s together" % lion.lock.title().to_lower() if lion.lock and lion.lock.alive() else "Hunt what is nearest"
		"follow": return "Come to me and stay with me"
		"stay": return "Wait here until I call you"
		"cubs": return "Hide in the grass and wait" if cubs_out() else "Come along with me"
		"cuddle": return "Lie close together" if lion.pose == 2 else "Rub heads"
		"roar": return "All together, so that everyone hears it"
	return ""
func tell(what: String, whom: Node = null) -> void:
	var no := why(what, whom); if no != "": note.emit(no); return
	if what == "attack": life.words += 1
	if what != "cuddle": part()
	match what:
		"attack": _attack(whom)
		"follow":
			life.call_family(whom); var l := hear(whom).filter(func(q: Node) -> bool: return not (q is Mate and (q.duty or q.mode == Mate.NURSE)) and not (q is Cub and q.age < Cub.DEN_AGE and q.order == Cub.AUTO)); if l.size(): note.emit(does(l, "comes to you", "come to you"))
		"stay":
			life.words += 1; lion.moan(); var l := []
			for q in hear(whom):
				if q is Cub and (q.order == Cub.WITH_HIM or q == whom or not Savanna.in_den(q.me.position.x, q.me.position.z, 9.0) and q.age >= Cub.DEN_AGE) and q.told(Cub.WAIT): l.append(q)
				elif not q is Cub and q.hold(): l.append(q)
			note.emit(does(l, "stays here", "stay here") if l.size() else "They cannot do that now")
		"cubs": life.order_cubs()
		"cuddle": embrace(whom)
		"roar": _all = whom == null; lion._roar_now(lion.speed < 0.3 and Input.get_vector("left", "right", "forward", "back", 0.18).length() < 0.1)
## The old key: they wait if they are with him, and come if they wait.
func turn() -> void: tell("follow" if kin().any(func(q: Node) -> bool: return q is Mate and q.mode == Mate.STAY or q is Ally and q.wait) else "stay")
## Hyenas within reach that have not had enough yet.
func _foes() -> Array:
	var a := []; for h in herds: if h is Clan and not h.asleep and h.centre.distance_to(Vector2(lion.position.x, lion.position.z)) < 140.0: for m in h.members: if m.alive() and m.state != Prey.FLEE and m.position.distance_to(lion.position) < 48.0: a.append(m)
	return a
func _attack(whom: Node) -> void:
	var l := hear(whom).filter(func(q: Node) -> bool: return not q is Cub and not (q is Mate and (q.duty or q.mode == Mate.NURSE))); var h := prides.hostile() if prides else null
	if h:
		if h.mood != Pride.FIGHT:
			if prides.rival_near(lion.position, 45.0) == null: note.emit("They are still too far away"); return
			h._attack()
		for q in l: if far(q) > 40.0: q.come()
		lion.growl("snarl"); note.emit(does(l, "goes for them", "go for them")); return
	var foes := _foes()
	if foes.size():
		lion.growl("snarl"); for i in l.size(): foes.sort_custom(func(a: Prey, b: Prey) -> bool: return a.position.distance_to(l[i].me.position) < b.position.distance_to(l[i].me.position)); l[i].sic(foes[mini(i, foes.size() - 1)])
		note.emit(does(l, "goes for the hyenas", "go for the hyenas")); return
	var first := true
	for q in l: if q is Mate: var was: bool = q.quiet; q.quiet = not first; q.ask(); q.quiet = was; first = false
	var prey: Prey = lion.lock if lion.lock and lion.lock.alive() else null
	if prey == null: for q in l: if q is Mate and q.target != null and prey == null: for m: Prey in q.target.members: if m.alive() and (prey == null or m.position.distance_to(lion.position) < prey.position.distance_to(lion.position)): prey = m
	if prey == null or prey.herd is Giants: return
	var men := l.filter(func(q: Node) -> bool: return q is Ally); for q in men: q.sic(prey)
	if first and men.size(): note.emit(does(men, "goes after the %s", "go after the %s") % prey.title().to_lower())

func _physics_process(dt: float) -> void:
	if life == null: return
	_chorus(dt); _embrace(dt); _grow()
## The day a voice is ready.
func _grow() -> void:
	if Engine.get_physics_frames() % 60: return
	for c: Cub in life.cubs:
		if c.age >= Lion.GROWN and c.has_meta("voice") and not life.leaping: life.tell("%s roars like a grown lion now." % c.called); note.emit("%s has a real roar now" % c.called)
		if c.age < Lion.GROWN: c.set_meta("voice", true)
		elif c.has_meta("voice"): c.remove_meta("voice")
