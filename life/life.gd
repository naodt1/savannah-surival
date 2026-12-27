class_name Life
extends Node
## The long story: age, body, thirst and wounds, courtship, cubs, death, and the son who carries on.
const DAYS_PER_YEAR := 3.0        # days in the game for one year of a lion's life
const SONS := ["Jabari", "Kito", "Zuberi", "Faraji", "Baraka", "Juma", "Tamu", "Hodari", "Simba", "Rafiki", "Amani", "Bakari", "Chui", "Enzi", "Jengo", "Kamau", "Mosi", "Omari", "Sefu", "Tembo"]
const DAUGHTERS := ["Nia", "Asha", "Zuri", "Imani", "Neema", "Subira", "Malaika", "Sanaa", "Adia", "Dalila", "Eshe", "Halima", "Jamila", "Kamaria", "Layla", "Makena", "Nuru", "Rehema", "Safiya", "Tatu"]
var lion: Lion
var mate: Mate
var day: Daytime
var world: Savanna
var herds: Array[Herd] = []
var age := 3.0
var his_name := "Jabari"
var her_name := "Sanaa"
var her_age := 3.4
var male := true                  # you; your companion is the other
var genes := Genes.plain()
var her_genes := Genes.wild()
var overdue := 0.0
var sister: Mate                  # a second lioness: hers, or your own sister
var sis_name := "Nia"
var sis_age := 3.0
var _past: Array[String] = []
var sis_genes := Genes.wild()
func _girl() -> String:
	var used := [his_name, her_name, sis_name] + _past; for c in cubs: used.append(c.called)
	return DAUGHTERS.filter(func(q: String) -> bool: return not used.has(q)).pick_random()
## The lioness who is left takes the first one's place.
func _promote() -> void:
	var a := mate.me; var b := sister.me; var at := b.global_position; var f := b.hunt.food; var w := b.hunt.water; var hp := b.health
	her_name = sis_name; her_age = sis_age; her_genes = sis_genes; var nursing := sister.duty; sister.die(); b.visible = false; mate.revive(at)
	expecting = sis_exp; sis_exp = -1.0; for c in cubs: if c.dam == 2: c.dam = 1
	if nursing: mate.to_den()
	a.hunt.food = f; a.hunt.water = w; a.health = hp; a.scars = b.scars; b.scars = []; apply()
func he() -> String: return "he" if male else "she"
func him() -> String: return "him" if male else "her"
func his() -> String: return "his" if male else "her"
## Heavy lions stand a little taller too.
static func frame(g: Dictionary) -> float: return 1.0 + 0.030 * float(g.build) + 0.035 * float(g.get("height", 0.0))
## Starts the story again with the lion you made.
func begin() -> void:
	Scars.today = day.days; if day.weather: day.weather.begin()
	if heshima: heshima.begin()
	News.now = day.days; News.clear()                     # nobody knows this lion yet
	her_name = (DAUGHTERS if male else SONS).filter(func(q: String) -> bool: return q != his_name).pick_random(); her_age = 3.4 if male else 4.6; story.clear(); her_genes = Genes.wild(); sis_name = _girl(); sis_age = 3.2; sis_genes = Genes.mix(her_genes if male else genes, Genes.wild()); stolen.clear()
	if mate: mate.me.scars = Scars.wild(her_age, not male)
	if sister: sister.me.scars = Scars.wild(sis_age, false)
	for s in lion.scars: s.t = day.days - 30.0
	if male: for w in [mate, sister]: if w: w.away()      # a young male starts with nothing: land, food and lionesses he must win
	apply()
	tell("%s is driven out of his father's pride." % his_name if male else "%s and her sister %s take land beside the pride they were born in." % [his_name, sis_name])
func _dress(l: Lion, m: bool, g: Dictionary, a: float) -> void:
	l.genes = g; l.male = m; l.rig.show_scars(l.scars); l.set_size(size_at(a, m) * frame(g)); l.rig.set_age(a, m); l.voice = 1.0 if m else 1.16; l.sneak = 1.0 if m else 0.87
var span := 14.0                  # the year age itself will end him
var generation := 1
var health := 1.0
var cubs: Array[Cub] = []
var expecting := -1.0             # days until the cubs come
var raised := 0
var story: Array[String] = []     # lines for the journal
var stolen: Array = []            # who strange males took with the den: 1 companion, 2 second lioness
var together := -1.0              # courtship, seconds in
var over := false
var _seen := -1.0
var _look := -1.0
var _warned := {}
var heshima: Heshima
signal note(text: String)
signal chapter(title: String, text: String)     # fades the screen over a jump in time
signal skipped(months: int, changes: Array[String])
signal died(cause: String, heir: Cub)
signal born(n: int)
signal grown(called: String)
signal passed_on                 # a son or daughter goes on with the story

## A grown lioness stands about an eighth lower than a male and weighs some 130 kg to his 190.
static func size_at(a: float, male := true) -> float:
	var t := [[0.0, 0.30], [0.5, 0.50], [1.0, 0.66], [2.0, 0.86], [3.0, 0.96], [4.5, 1.0]]; var s := 1.0
	for i in range(1, t.size()): if a <= t[i][0]: s = lerpf(t[i - 1][1], t[i][1], (a - t[i - 1][0]) / (t[i][0] - t[i - 1][0])); break
	return s * (1.0 if male else lerpf(1.0, 0.88, clampf(a / 3.5, 0.0, 1.0)))
## Strength and speed through life: still growing at three, best from five to nine, then slowly fading.
static func vigour_at(a: float) -> float: return lerpf(0.95, 1.0, smoothstep(3.0, 5.0, a)) * lerpf(1.0, 0.62, smoothstep(9.0, 15.0, a))
func stage() -> String:
	return ("Young male" if male else "Young lioness") if age < 4.5 else "In %s prime" % his() if age < 9.0 else "Past %s prime" % his() if age < 11.5 else "An old lion" if male else "An old lioness"
func _ready() -> void:
	_seen = day.days; lion.hurt.connect(_on_hurt); span = randf_range(13.0, 15.5); apply()
	if story.is_empty(): tell("%s is driven out of his father's pride." % his_name)
static func date(days: float) -> String: return "Year %d, month %d" % [int(days / DAYS_PER_YEAR) + 1, int(fmod(days, DAYS_PER_YEAR) / DAYS_PER_YEAR * 12.0 + 0.001) + 1]
func tell(t: String) -> void: story.append("%s.  %s" % [date(day.days), t])
## How long a lion lasts, in days of the game. A full belly is gone in five days, and he starves after about two weeks.
## Without water he is dry after two and a half days and dead after about four. Small bodies run out sooner.
const FED := 5.0; const STARVE := 9.0; const WET := 2.5; const PARCH := 1.5
static func _live(l: Lion, days: float, hp: float, small := 1.0) -> float:
	var h := l.hunt; var n := clampi(ceili(days / 0.05), 1, 400); var d := days / n * small; var lying := l.pose == 2
	var work := 3.0 if l.speed > 10.0 else 1.6 if l.speed > 6.0 else 2.2 if h.state == Hunt.HOLD or h.state == Hunt.CARRY else 0.8 if lying else 1.0; var heat := 1.25 if Savanna.daylight > 0.5 and not lying else 1.0
	if days > 0.02: work = 0.9; heat = 1.0            # a jump in time, not this moment's effort
	else: heat *= Weather.hauls
	work *= Options.hunger()
	for i in n:
		h.food = maxf(h.food - d / FED * work * Genes.hunger(l.genes, l.male) * l.milk, 0.0); h.water = maxf(h.water - d / sqrt(small) / WET * work * heat * Genes.thirst(l.genes) * l.milk, 0.0)
		if h.food <= 0.0: hp -= d / STARVE
		elif h.food < 0.1: hp -= d / 25.0
		if h.water <= 0.0: hp -= d / sqrt(small) / PARCH
		elif h.water < 0.1: hp -= d / 6.0
		if hp > 0.0 and h.food > 0.25 and h.water > 0.25: hp = minf(hp + d / (2.0 if lying else 3.0), 1.0)
	return hp
## Sends an animal of the family to drink when water is near; steer(direction, gait) walks it there. True while it is busy.
static func drink(l: Lion, near: float, steer: Callable) -> bool:
	var h := l.hunt
	if h.state == Hunt.DRINK: l.pose = 0; l.auto.eat = h.water < 0.98; return true
	if h.state != Hunt.NONE or h.water > (0.93 if l.has_meta("thirsty") else 0.75): l.remove_meta("thirsty") if l.has_meta("thirsty") else null; return false
	var p := Vector2(l.position.x, l.position.z); var q := Savanna.pool_at(p); var v := Vector2(q.x, q.y) - p
	if v.length() > 24.0 * q.w + near: l.remove_meta("thirsty") if l.has_meta("thirsty") else null; return false
	l.set_meta("thirsty", true); l.pose = 0
	if h._shore(): l.auto.eat = true
	elif v.length() > 27.0 * q.w: steer.call(v, "trot")
	else: l.jogging = false; l.auto.y = -0.8; l.auto.yaw = atan2(-v.x, -v.y)      # straight down the bank
	return true
func _on_hurt(harm: float) -> void: health -= harm * Options.harm()

## Puts the years onto the body.
func apply() -> void:
	Scars.today = day.days
	lion.vigour = vigour_at(age) * lerpf(0.72, 1.0, smoothstep(0.0, 0.6, health)); lion.hunt.power = lion.vigour * Genes.grip(genes, male); _dress(lion, male, genes, age)
	if mate: _dress(mate.me, not male, her_genes, her_age); mate.me.vigour = vigour_at(her_age) * lerpf(0.6, 1.0, smoothstep(0.0, 0.6, mate.me.health)); mate.me.hunt.power = (0.55 if male else 0.72) * mate.me.vigour * Genes.grip(her_genes)
	if mate: mate.me.set_meta("called", her_name)
	if sister: _dress(sister.me, false, sis_genes, sis_age); sister.me.set_meta("called", sis_name); sister.quiet = male; sister.me.vigour = vigour_at(sis_age) * lerpf(0.6, 1.0, smoothstep(0.0, 0.6, sister.me.health)); sister.me.hunt.power = 0.55 * sister.me.vigour * Genes.grip(sis_genes)
	lion.milk = 1.35 if milks(0) else 1.0; if mate: mate.me.milk = 1.35 if milks(1) else 1.0
	if sister: sister.me.milk = 1.35 if milks(2) else 1.0
	for c in cubs: c.me.rig.show_scars(c.me.scars); c.apply()

func _physics_process(dt: float) -> void:
	if over: return
	if Engine.get_physics_frames() % 12 == 0: _stealth()
	var d := day.days - _seen; _seen = day.days
	var h := lion.hunt
	if d > 0.0:
		var y := d / DAYS_PER_YEAR; age += y; her_age += y; sis_age += y; health = _live(lion, d, health); _family(d)
	_warn("food", h.food < 0.12, "You are starving. Hunt, or go home to the den"); _warn("water", h.water < 0.15, "You need water. The map shows the pools"); _warn("health", health < 0.3, "Badly hurt. Eat, drink and lie down")
	if absf(age - _look) > 0.02 or Engine.get_physics_frames() % 120 == 0: _look = age; apply()
	_court(dt)
	if health <= 0.0: die(_cause(h))
	elif age > span and h.state == Hunt.NONE: die("age")
## A mane shows in the open, so males hunt from thick cover; lionesses are harder to notice anywhere.
func _stealth() -> void:
	for l in [lion, mate.me if mate else null, sister.me if sister else null]: if l: l.sneak = lerpf(1.06, 0.74, world.cover(l.position.x, l.position.z)) if l.male else 0.86
static func _cause(h: Hunt) -> String: return h.lion.beaten_by() if h.food > 0.0 and h.water > 0.0 and h.lion.beaten_by() != "" else "thirst" if h.water <= 0.0 else "hunger" if h.food < 0.1 else "thirst" if h.water < 0.1 else "wounds"
func _warn(k: String, on: bool, t: String) -> void:
	if on and not _warned.get(k, false): note.emit(t)
	_warned[k] = on or _warned.get(k, false) and (health < 0.4 if k == "health" else lion.hunt.food < 0.25 if k == "food" else expecting >= 0.0 if k == "cubs" else lion.hunt.water < 0.3)

# ---------------------------------------------------------------- the family
## Who is who for the cubs: 0 is you, 1 your companion, 2 the second lioness, -1 nobody left.
var sis_exp := -1.0               # days until the second lioness has her cubs
var courting: Mate
func who(w: Mate) -> int: return 2 if w == sister else 1
func name_of(k: int) -> String: return his_name if k == 0 else sis_name if k == 2 else her_name
func with(k: int) -> Mate: return mate if k == 1 else sister if k == 2 else null
func here(k: int) -> bool: var w := with(k); return k == 0 or w != null and not w.gone
func due(k: int) -> float: return sis_exp if k == 2 else expecting if (k == 0) != male else -1.0
## Has milk: a mother with cubs still in the den.
func milks(k: int) -> bool: return cubs.any(func(c: Cub) -> bool: return c.dam == k and c.age < Cub.DEN_AGE and not c.gone)
const REST := 1.6                 # years before a mother is ready again, if her cubs live
const MOUTHS := 10
## A mother is dead: another who has milk takes in the small ones.
func _orphans(k: int) -> void:
	var to := -1
	for q in [0, 1, 2]: if q != k and not (q == 0 and male) and here(q) and milks(q): to = q
	var small := 0
	for c in cubs: if c.dam == k: small += 1 if c.age < Cub.DEN_AGE else 0; c.dam = to if c.age < Cub.DEN_AGE else -1; c._unfed = 0.0
	if small > 0: note.emit(("%s takes in %s cubs" % [name_of(to), name_of(k) + "'s"] if to > 0 else "You have milk for %s's cubs too" % name_of(k)) if to >= 0 else "%s's cubs have no milk now" % name_of(k))
func why_not(w: Mate = mate) -> String:
	if w == null or w.gone: return "No lioness here. Beat the males of a pride on their own land, and choose one there" if male else "There is no male here"
	var k := who(w) if male else 0; var her := name_of(k)
	if due(k) >= 0.0: return "%s is already carrying cubs" % her if male else "You are already carrying cubs"
	if cubs.any(func(c: Cub) -> bool: return c.dam == k and c.age < REST): return "%s still has small cubs to raise" % her if male else "You still have small cubs to raise"
	if cubs.size() >= MOUTHS: return "There are enough cubs to feed"
	var hers := sis_age if k == 2 else her_age if k == 1 else age
	if age < 3.0 or hers < 2.8: return "Too young"
	if hers > 13.0: return "%s is too old for another litter" % her if male else "You are too old for another litter"
	if lion.hunt.food < 0.35 or lion.hunt.water < 0.25: return "Eat and drink first"
	if lion.hunt.state != Hunt.NONE or w.me.hunt.state != Hunt.NONE or w.mode == Mate.CHASE: return "Not now"
	return ""
## The one beside you: the nearest who is ready, or else the nearest.
func partner(ready := true) -> Mate:
	var best: Mate = null; var bd := 6.0 if ready else INF
	for w in ([mate, sister] if male else [mate]):
		if w == null or w.gone: continue
		var d := lion.position.distance_to(w.me.position)
		if d < bd and (not ready or why_not(w) == ""): bd = d; best = w
	return best
func can_court() -> bool: return together < 0.0 and lion.speed < 0.4 and partner() != null
## A lioness of a pride whose males you drove out: you may choose her. Two can live with you.
func wild_one() -> Rival:
	if not male or prides == null or not prides.is_inside_tree() or prides._near == null or not prides._near.yours or not (mate and mate.gone or sister and sister.gone): return null
	var best: Rival = null; var bd := 6.0
	for b in prides._near.bodies: var d := b.me.position.distance_to(lion.position); if not b.card.male and not b.card.get("kin", false) and b.card.age >= 2.8 and b.me.health > 0.0 and d < bd: bd = d; best = b
	return best
func _choose(r: Rival) -> Mate:
	var first := mate != null and mate.gone; var w := mate if first else sister; var at := r.me.global_position; var way := r.me.heading; var c: Dictionary = r.card; var hp := r.me.health; var from := r.group.name; prides.release(r)
	var nm: String = c.name; if nm in [his_name, her_name, sis_name] or cubs.any(func(q: Cub) -> bool: return q.called == nm): nm = _girl()
	if first: her_name = nm; her_age = c.age; her_genes = Genes.read(c.get("genes"))
	else: sis_name = nm; sis_age = c.age; sis_genes = Genes.read(c.get("genes"))
	w.me.scars = c.get("scars", []); w.revive(at); w.me.heading = way; w.me.rotation.y = way; w.me.health = hp; w.me.hunt.food = 0.8; w.me.hunt.water = 0.8; alone = 0.0; apply(); w.me.rig.reset_pose()
	tell("%s of the %s chooses %s." % [nm, from, his_name]); note.emit("%s goes with you now" % nm)
	if first and Vector2(at.x, at.z).distance_to(Savanna.DEN) > 250.0: get_tree().create_timer(6.0, false).timeout.connect(func() -> void: note.emit("Simba Kopje has a cave no lion holds. A good den for cubs"))
	return w
func court(w: Mate = null) -> void:
	if together >= 0.0: return
	if w == null and realm and realm.offer(): realm.join(realm.offer()); return
	if w == null: w = partner()
	if w == null:
		var r := wild_one()
		if r:
			if lion.hunt.food < 0.35 or lion.hunt.water < 0.25: note.emit("Eat and drink first"); return
			if lion.hunt.state != Hunt.NONE or lion.speed > 1.0: note.emit("Not now"); return
			w = _choose(r)
	if w == null: w = partner(false)
	var no := why_not(w)
	if no == "" and lion.position.distance_to(w.me.position) > 6.0: no = "%s is too far away" % name_of(who(w))
	if no != "": note.emit(no); return
	together = 0.0; lion.lock = null; lion.held = true; courting = w; w.court = true; w.own = false
func _apart() -> void:
	if together >= 0.0: together = -1.0; lion.held = false; lion.greet = Vector3.ZERO
	if courting: courting.court = false
	courting = null
func _court(dt: float) -> void:
	if together < 0.0: return
	if courting == null or courting.gone: _apart(); return
	together += dt; var v := courting.me.position - lion.position; lion.greet = v.normalized(); courting.me.rig.look_dir = -v.normalized()
	if together > 6.0:
		var w := courting; _apart(); var her := name_of(who(w))
		if male and w == sister: sis_exp = 0.9
		else: expecting = 0.9
		chapter.emit("Two days together", "%s and %s leave the others behind.\nThey hunt little, sleep close, and the plain is theirs." % [his_name, her])
		tell("%s and %s stay together." % [his_name, her]); day.advance(1.0)
## A sister does not wait for you: she goes to the male herself, most often when you carry cubs too, so that they grow up together.
func _sister_courts(d: float) -> void:
	if male or mate == null or mate.gone or sister == null or sister.gone or sis_exp >= 0.0 or day.days < 1.0 or cubs.size() >= MOUTHS: return
	if sis_age < 2.8 or sis_age > 13.0 or sister.me.hunt.food < 0.35 or sister.duty or cubs.any(func(c: Cub) -> bool: return c.dam == 2 and c.age < REST): return
	if randf() < 1.0 - exp(-d * (1.6 if expecting >= 0.0 or milks(0) else 0.22)): sis_exp = 1.0; tell("%s and %s stay together." % [her_name, sis_name]); note.emit("%s is carrying %s's cubs" % [sis_name, her_name])
# ---------------------------------------------------------------- letting the months go by
var leaping := false
## Why this is no moment for it, or "".
func no_leap() -> String:
	if over or lion.held or together >= 0.0: return "Not now"
	if prides and prides.is_inside_tree() and (prides.hostile() or prides.taken): return "Not while other lions are against you"
	if Clan.mobbing(lion): return "Not while hyenas are around you"
	if lion.hunt.state != Hunt.NONE or not lion.is_on_floor() or lion.springing: return "Finish this first"
	if cubs.any(func(c: Cub) -> bool: return c.threat > 0.0): return "Not while a cub is in danger"
	if lion.hunt.food < 0.10 or lion.hunt.water < 0.10 or health < 0.30: return "Too weak. Eat, drink and rest first"
	return ""
## Half a year or so in one go. They hunt, drink and rest as lions do; cubs are born, grow and leave; the season turns.
func leap(months: int) -> void:
	var d := months / 12.0 * DAYS_PER_YEAR; var n := ceili(d / 0.05); var s := d / n; var from := age; var told := story.size(); leaping = true; lion.lock = null; lion.pose = 0
	for q in [mate, sister]: if q and not q.gone: q.me.hunt.let_go(); q.me.hunt.state = Hunt.NONE; q.own = false; if not q.duty: q.leave_den()
	for c in cubs: c.me.hunt.let_go(); c.me.hunt.state = Hunt.NONE; c._meal = null; c._give_up(0.0)
	for h in herds: h.forget()
	for h in herds: for m in h.members.duplicate(): if m.state == Prey.DEAD: h.members.erase(m); m.queue_free()
	for i in n:
		day.days += s; age += s / DAYS_PER_YEAR; her_age += s / DAYS_PER_YEAR; sis_age += s / DAYS_PER_YEAR; health = minf(health + s, 1.0)
		var all: Array[Lion] = [lion]; for q in [mate, sister]: if q and not q.gone: all.append(q.me)
		for c in cubs: all.append(c.me); c._unfed = 0.0; c.threat = 0.0
		for l in all: l.hunt.food = maxf(l.hunt.food, 0.75); l.hunt.water = maxf(l.hunt.water, 0.8)
		if expecting >= 0.0 and expecting <= s and (here(1) or not male):
			if male: mate.to_den()
			_birth(1 if male else 0)
		if sis_exp >= 0.0 and sis_exp <= s and here(2): sister.to_den(); _birth(2)
		_family(s)
		if age > span: break                     # his time is up: no skipping past it
	_seen = day.days; day.hour = 7.2; day.apply(); lion.stamina = 1.0; lion.winded = false; overdue = 0.0
	if prides and prides.is_inside_tree(): prides.leap(d); if realm: realm.leap(d)
	apply(); _gather(); leaping = false
	if age > span: die("age"); return
	skipped.emit(months, _changes(months, from, told))
var _stage := {}                  # cub -> what was last said about it, so nothing is told twice
const STAGES := ["on milk in the den", "big enough to follow you", "learning to hunt", "nearly grown"]
## Only what is different from the last time: births, losses, a cub that can do something new, the lion himself.
func _changes(months: int, from: float, told: int) -> Array[String]:
	var out: Array[String] = []; var groups := {}
	var same := {}                                                        # two sons leave: one line, not two
	for t in story.slice(told):
		if " born to " in t: continue
		var say: String = t.get_slice(".  ", 1).trim_suffix("."); var cut := say.find(" is grown")
		if cut < 0: out.append(say)
		else: (same.get_or_add(say.substr(cut), []) as Array).append(say.left(cut))
	for q in same:
		var k: Array = same[q]; out.append(k[0] + q if k.size() == 1 else ", ".join(k.slice(0, -1)) + " and " + k[-1] + q.replace(" is grown", " are grown").replace("with her own pride", "with prides of their own").replace("settles", "settle"))
	for c in cubs:
		var m := c.age * 12.0; var st := 0 if m < Cub.DEN_AGE * 12.0 else 1 if m < 12.0 else 2 if m < 28.0 else 3; var born := m < months + 0.5
		if _stage.get(c, -1) == st and not born: continue
		_stage[c] = st; (groups.get_or_add([st, born, c.dam if born else 0], []) as Array).append(c.called)
	for c in _stage.keys(): if not is_instance_valid(c) or not c in cubs: _stage.erase(c)
	for g in groups:
		var k: Array = groups[g]; var one := k.size() == 1; var who: String = k[0] if one else ", ".join(k.slice(0, -1)) + " and " + k[-1]
		out.append("%s born to %s, %s" % [who, name_of(g[2]), STAGES[g[0]]] if g[1] else "%s: %s" % [who, STAGES[g[0]]])
	if male and from < 5.0 and age >= 5.0: out.append("His mane is full and dark now")
	elif from < 9.5 and age >= 9.5: out.append("%s is greying, and slower than before" % his_name)
	return out
static func _years(a: float) -> String: var h := roundi(a * 2.0); return str(h / 2) + (" and a half" if h % 2 else "")
## Afterwards the family is together: at the den if there are cubs, otherwise around him.
func _gather() -> void:
	var at := Vector2(lion.position.x, lion.position.z); var out := Savanna.DEN_OUT
	if cubs.size() and not (prides and prides.taken): at = Savanna.DEN + out * 9.0; _set_down(lion, at, 0.0); lion.heading = atan2(-out.x, -out.y); lion.rotation.y = lion.heading
	for q in [mate, sister]:
		if q == null or q.gone: continue
		if q.duty: q.me.global_position = Vector3(Savanna.DEN.x, Savanna.DEN_FLOOR + 0.1, Savanna.DEN.y) + (Vector3(out.y, 0, -out.x) * 1.4 if q == sister else Vector3.ZERO); q.me.speed = 0.0; q.me.velocity = Vector3.ZERO; q.me.rig.reset_pose()
		else: _set_down(q.me, at, 3.0)
	for c in cubs: if c.age >= Cub.DEN_AGE: c.order = Cub.AUTO; _set_down(c.me, at, 4.5)
func _set_down(l: Lion, at: Vector2, far: float) -> void:
	var q := at
	for i in 30:
		q = at + Vector2.from_angle(randf() * TAU) * (far + i * 0.15) if far > 0.0 else at
		if world.is_free(q, 0.8) and Savanna.pool_dist(q) > 12.0: break
	l.global_position = Vector3(q.x, world.ground(q.x, q.y) + 0.1, q.y); l._safe = l.global_position; l.velocity = Vector3.ZERO; l.speed = 0.0; l.pose = 0; l.rig.reset_pose()
## A companion's time comes: she goes to the den, and has them there.
func _comes(k: int, d: float) -> float:
	var w := with(k); var left := maxf(due(k) - d, 0.0)
	if left < 0.25 and not w.duty and w.me.hunt.state == Hunt.NONE and not w.court: w.to_den(); note.emit("%s goes to the den to have her cubs" % name_of(k))
	return left
var prides: Prides; var realm: Realm
## Strange males have the den: she goes with them, as lionesses must, until he wins it back.
func lose_pride() -> void:
	expecting = -1.0; sis_exp = -1.0; _apart(); stolen.clear(); if mate and not mate.gone: mate.away(); alone = 0.0; stolen.append(1)
	if male and sister and not sister.gone: sister.away(); stolen.append(2)
	if male and stolen.is_empty(): tell("Strange males take Simba Kopje."); chapter.emit("The kopje is taken", "Strange males hold the den.\nHeal, and win it back."); return
	if not male:                                                   # new males take over the pride, not the lioness
		alone = 1.9; tell("Strange males drive %s away from Simba Kopje." % her_name); chapter.emit("New males", "They have driven %s away, and no small cub was spared.\nThe land is still yours. One of them will stay." % her_name); return
	tell("Strange males take Simba Kopje. %s stays with them." % her_name); chapter.emit("The kopje is taken", "Strange males hold the den, and %s is with them.\nHeal, and win it back." % her_name)
func lioness_back() -> void:
	if sister and sister.gone and 2 in stolen: sister.revive(Vector3(Savanna.DEN.x + Savanna.DEN_OUT.x * 12.0, world.ground(Savanna.DEN.x + Savanna.DEN_OUT.x * 12.0, Savanna.DEN.y + Savanna.DEN_OUT.y * 12.0) + 0.1, Savanna.DEN.y + Savanna.DEN_OUT.y * 12.0))
	if mate and mate.gone and 1 in stolen: mate.revive(Vector3(Savanna.DEN.x + Savanna.DEN_OUT.x * 9.0, world.ground(Savanna.DEN.x + Savanna.DEN_OUT.x * 9.0, Savanna.DEN.y + Savanna.DEN_OUT.y * 9.0) + 0.1, Savanna.DEN.y + Savanna.DEN_OUT.y * 9.0)); apply()
	tell("%s wins back Simba Kopje." % his_name); note.emit("The kopje is yours again. %s is there" % her_name if 1 in stolen else "The kopje is yours again"); stolen.clear()
var alone := 0.0                  # days since the lioness died
func _lose_her() -> void:
	var why := _cause(mate.me.hunt); if courting == mate: _apart()
	mate.die(); alone = 0.0; tell("%s dies of %s." % [her_name, why]); note.emit("%s has died of %s" % [her_name, why])
	if male: expecting = -1.0; _orphans(1)
	if male and sister and not sister.gone: _promote()
func _new_her() -> void:
	var old := her_name; her_genes = Genes.wild(); her_name = (DAUGHTERS if male else SONS).filter(func(s: String) -> bool: return s != old and s != his_name and not cubs.any(func(c: Cub) -> bool: return c.called == s)).pick_random(); her_age = 3.2; mate.me.scars = Scars.wild(her_age, not male); var p := Vector2(lion.position.x, lion.position.z); var at := p
	for i in 40: at = p + Vector2.from_angle(randf() * TAU) * 34.0; if world.is_free(at, 1.5) and Savanna.inside(at, 20.0) and Savanna.pool_dist(at) > 26.0: break
	mate.revive(Vector3(at.x, world.ground(at.x, at.y) + 0.1, at.y)); apply(); var who := "a lioness" if male else "a male"; tell("%s, %s without a pride, joins %s." % [her_name, who, him()]); note.emit("%s, %s without a pride, joins you" % [her_name, who])
func _family(d: float) -> void:
	if sister and not sister.gone:
		sister.me.health = _live(sister.me, d, sister.me.health)
		if sister.me.health <= 0.0: 
			var why := _cause(sister.me.hunt)
			if courting == sister: _apart()
			sister.die(); sis_exp = -1.0; tell("%s dies of %s." % [sis_name, why]); note.emit("%s has died of %s" % [sis_name, why]); _orphans(2)
	if mate:
		if mate.gone:
			alone += d
			if alone > 0.7 and mate.me.visible: mate.away()
			if alone > 2.0 and not male and not (prides and prides.taken) and lion.hunt.state == Hunt.NONE: _new_her()
		else:
			mate.me.health = _live(mate.me, d, mate.me.health)
			if mate.me.health <= 0.0: _lose_her()
	_sister_courts(d); var born := false
	if expecting >= 0.0 and male and here(1):
		expecting = _comes(1, d)
		if expecting <= 0.0 and mate.mode == Mate.NURSE and (mate.at_den() or mate.t_home() > 90.0): _birth(1); born = true
	elif expecting >= 0.0 and not male:
		expecting = maxf(expecting - d, 0.0); _warn("cubs", expecting < 0.25, "Your cubs are coming. Go home to the den"); overdue = overdue + d if expecting <= 0.0 else 0.0
		if expecting <= 0.0 and lion.hunt.state == Hunt.NONE and (_in_den() or overdue > 0.3): _birth(0); born = true
	if sis_exp >= 0.0 and here(2):
		sis_exp = _comes(2, d)
		if sis_exp <= 0.0 and not born and sister.mode == Mate.NURSE and (sister.at_den() or sister.t_home() > 90.0): _birth(2)
	for c in cubs.duplicate():
		c.grow(d)
		if c.gone: cubs.erase(c); var why := _cause(c.me.hunt); tell("%s was killed by %s." % [c.called, c.killed] if c.killed != "" else "%s dies of %s." % [c.called, why]); note.emit("%s have killed %s" % [c.killed.capitalize().replace(" Lions", " lions"), c.called] if c.killed != "" else "%s has died of %s" % [c.called, why]); c.me.health = 0.0; c.me.auto = {x = 0.0}; c.me.pose = 2; get_tree().create_timer(90.0, false).timeout.connect(c.me.queue_free); c.queue_free()
		elif c.age >= 3.6:
			cubs.erase(c); raised += 1; grown.emit(c.called)
			if not c.male and not male and sister and sister.gone and not (prides and prides.taken):      # daughters stay on the land they were born on
				sis_name = c.called; sis_age = c.age; sis_genes = c.me.genes; sister.me.scars = c.me.scars; sister.revive(c.me.global_position); apply(); tell("%s is grown and stays with the pride." % c.called); note.emit("%s is grown. She stays and hunts with the pride" % c.called)
			elif c.male and realm and realm.keep_son(c): tell("%s is grown and stays at his father's side." % c.called); note.emit("%s is grown. He stays, and fights beside you" % c.called)
			elif c.male: tell("%s is grown and must leave, as sons do." % c.called); note.emit("%s is grown. Sons must leave and find their own land" % c.called)
			elif realm and _settles(c): pass
			else: tell("%s is grown and settles nearby with her own pride." % c.called); note.emit("%s is grown, and starts a pride of her own nearby" % c.called)
			c.me.queue_free(); c.queue_free()
	for k in [1, 2]:
		var w := with(k); if w == null or w.gone or w.mode != Mate.NURSE or due(k) >= 0.0 or milks(k): continue
		w.leave_den(); var grown := cubs.any(func(c: Cub) -> bool: return c.dam == k); note.emit("%s leaves the den. %s" % [name_of(k), "Her cubs are big enough to follow you now. They need meat" if grown else "She has no cubs to nurse"])
func _settles(c: Cub) -> bool:
	var p := realm.settle(c); if p == null: return false
	tell("%s is grown and settles on the land of the %s." % [c.called, p.name]); note.emit("%s is grown. She lives on the land of the %s now, and keeps it for you" % [c.called, p.name]); return true
func _in_den() -> bool: return Vector2(lion.position.x, lion.position.z).distance_to(Savanna.DEN) < 4.5
func _birth(k: int) -> void:
	if k == 2: sis_exp = -1.0
	else: expecting = -1.0
	var w := with(k); var m := w.me if w else lion
	if not (w.at_den() if w else _in_den()): m.global_position = Vector3(Savanna.DEN.x, Savanna.DEN_FLOOR + 0.1, Savanna.DEN.y); m.speed = 0.0; m.rig.reset_pose()
	var n := randi_range(2, 3); var names: Array[String] = []; var from: Dictionary = genes if male or k == 0 else her_genes; var by: Dictionary = her_genes if k < 2 else sis_genes; var others := cubs.any(func(c: Cub) -> bool: return c.age < Cub.DEN_AGE)
	var told: Array[String] = []
	for i in n: var c := add_cub(0.0, randf() < 0.5, "", Vector3.INF, Genes.mix(from, by), k); names.append(c.called); told.append("%s, a %s" % [c.called, "son" if c.male else "daughter"])
	tell("%s are born to %s at Simba Kopje." % [" and ".join([", ".join(names.slice(0, -1)), names[-1]]), name_of(k)]); born.emit(n)
	if not leaping: chapter.emit("%s cubs" % ["", "", "Two", "Three", "Four"][n], "%s\n\n%s" % ["\n".join(told), "They are yours. They live on your milk. Do not stay away a whole day." if k == 0 else "%s is their mother. %s" % [name_of(k), "She and the other mother will nurse all the cubs together." if others else "They will stay in the den for now. Bring meat home." if male else "They will stay in the den for now."]])
func add_cub(a: float, male: bool, called := "", at := Vector3.INF, g := {}, dam := -9) -> Cub:
	var l := Lion.new(); var o := Savanna.DEN + Vector2.from_angle(randf() * TAU) * 1.5; l.position = at if at.is_finite() else Vector3(o.x, Savanna.DEN_FLOOR + 0.1, o.y); l.auto = {x = 0.0}; l.cub = true
	get_parent().add_child(l); l.genes = Genes.mix(genes, her_genes) if g.is_empty() else Genes.read(g); l.voice = 1.6; l.hunt.tame = true; l.hunt.food = 1.0; l.hunt.water = 1.0
	if called == "":
		var used := cubs.map(func(c: Cub) -> String: return c.called); var from: Array = (SONS if male else DAUGHTERS).filter(func(s: String) -> bool: return s != his_name and s != her_name and s != sis_name and not used.has(s)); called = from.pick_random() if from.size() else "Mdogo"
	var c := Cub.new(); c.me = l; l.mind = c; c.boss = lion; c.life = self; c.dam = dam if dam > -9 else 1 if male else 0; c.world = world; c.herds = herds; c.age = a; c.male = male; c.called = called; c.slot = cubs.size(); cubs.append(c); get_parent().add_child(c); c.apply(); return c

# ---------------------------------------------------------------- endings
## The soft call: whoever hears it comes.
const HEARD := 260.0
## Tells the cubs to come along, or to hide where they are.
func order_cubs() -> void:
	if cubs.is_empty(): note.emit("You have no cubs yet"); return
	var near: Array[Cub] = []; for c in cubs: if c.me.position.distance_to(lion.position) < HEARD: near.append(c)
	if near.is_empty(): note.emit("The cubs are too far away to hear"); return
	if not lion.moan() and not lion._voice.playing: return
	var go := not near.any(func(c: Cub) -> bool: return c.order == Cub.WITH_HIM); var small := 0
	for c in near: if not c.told(Cub.WITH_HIM if go else Cub.WAIT): small += 1
	note.emit("They are too small to leave the den" if small == near.size() else "The cubs come with you" if go else "The cubs hide and wait")
var words := 0                    # the last thing said counts
func call_family(whom: Node = null) -> void:
	words += 1; var now := words
	if not lion.moan() and not lion._voice.playing: return
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
		if over: return
		if now != words: return
		for q in ([mate, sister] + (realm.brothers() if realm else []) + cubs): if q != null and is_instance_valid(q) and (whom == null or q == whom) and not q.get("gone") and q.me.position.distance_to(lion.position) < HEARD: q.come())
func heir() -> Cub:
	var best: Cub = null
	for c in cubs: if best == null or (c.male == male and best.male != male) or c.male == best.male and c.age > best.age: best = c      # like follows like, but any cub can
	return best
func die(cause: String) -> void:
	if over: return
	over = true; lion.hunt.let_go(); lion.lock = null; lion.held = true; lion.pose = 2; lion.greet = Vector3.ZERO
	tell("%s dies of %s, aged %d." % [his_name, {age = "old age"}.get(cause, cause), int(age)]); died.emit(cause, heir())
## The son takes his father's place, some years on if he was still small.
func carry_on(c: Cub) -> void:
	var wait := maxf(3.0 - c.age, 0.0); var father := his_name; _past.append(father); generation += 1; News.older(6.0); passed_on.emit.call_deferred()
	lion.global_position = Vector3(Savanna.DEN.x, Savanna.DEN_FLOOR + 0.1, Savanna.DEN.y) + Vector3(Savanna.DEN_OUT.x, 0, Savanna.DEN_OUT.y) * 5.0; lion.heading = atan2(-Savanna.DEN_OUT.x, -Savanna.DEN_OUT.y); lion.rotation.y = lion.heading; lion.speed = 0.0; lion.velocity = Vector3.ZERO
	male = c.male; his_name = c.called; genes = c.me.genes; lion.scars = c.me.scars; her_genes = Genes.wild(); age = maxf(c.age, 3.0)
	var sons := cubs.filter(func(q: Cub) -> bool: return q != c and q.male and q.age > 1.8 and q.me.health > 0.0).map(func(q: Cub) -> Dictionary: return {name = q.called, age = maxf(q.age + wait, 3.0), genes = q.me.genes, scars = q.me.scars, son = true})
	for q in cubs: q.me.queue_free(); q.queue_free()
	cubs.clear(); day.advance(wait * DAYS_PER_YEAR); _seen = day.days; expecting = -1.0; sis_exp = -1.0; _apart(); health = 1.0; span = randf_range(13.0, 15.5); over = false
	if prides: prides.inherit(wait); prides.next = day.days + 2.0; if realm: realm.inherit(wait, sons)
	lion.held = false; lion.pose = 0; lion.stamina = 1.0; lion.hunt.food = 1.0; lion.hunt.water = 1.0; lion.rig.lie = 0.0
	var old := her_name; her_name = (DAUGHTERS if male else SONS).filter(func(s: String) -> bool: return s != old and s != his_name).pick_random(); her_age = 3.2
	stolen.clear()
	if male:
		for w in [mate, sister]: if w: w.away()
		apply(); lion.rig.reset_pose(); tell("%s, son of %s, takes Simba Kopje. %s." % [his_name, father, "He is alone" if realm == null or realm.allies.is_empty() else "%s stands by him" % realm.allies[0].called]); return
	if mate: mate.me.scars = Scars.wild(her_age, not male); mate.court = false; mate.revive(lion.global_position + Vector3(2.0, 0.2, 1.0))
	if sister and sister.gone: sis_name = _girl(); sis_age = 3.2; sis_genes = Genes.wild(); sister.me.scars = Scars.wild(sis_age, false); sister.revive(lion.global_position + Vector3(-2.0, 0.2, 1.5))
	apply(); lion.rig.reset_pose(); tell("%s, %s of %s, takes Simba Kopje. %s joins %s." % [his_name, "daughter", father, her_name, him()])

func to_dict() -> Dictionary:
	return {scars = lion.scars, her_scars = mate.me.scars if mate else [], sis_scars = sister.me.scars if sister else [], stolen = stolen, sis_exp = sis_exp, sis_name = sis_name, sis_age = sis_age, sis_genes = sis_genes, male = male, genes = genes, her_genes = her_genes, age = age, his = his_name, her = her_name, her_age = her_age, span = span, gen = generation, health = health, expecting = expecting, alone = alone, raised = raised, story = story, cubs = cubs.map(func(c: Cub) -> Dictionary: return {scars = c.me.scars, dam = c.dam, genes = c.me.genes, age = c.age, male = c.male, name = c.called, food = c.me.hunt.food, water = c.me.hunt.water, health = c.me.health, order = c.order, x = c.me.position.x, y = c.me.position.y, z = c.me.position.z})}
func from_dict(d: Dictionary) -> void:
	_apart(); stolen = d.get("stolen", [1, 2]).map(func(q: Variant) -> int: return int(q)); sis_exp = d.get("sis_exp", -1.0); male = d.get("male", true); sis_name = d.get("sis_name", "Subira"); sis_age = d.get("sis_age", 3.2); sis_genes = Genes.read(d.get("sis_genes")); genes = Genes.read(d.get("genes")); her_genes = Genes.read(d.get("her_genes")); age = d.age; his_name = d.his; her_name = d.her; her_age = d.her_age; span = d.span; generation = int(d.gen); health = d.health; expecting = d.expecting; alone = d.get("alone", 0.0); raised = int(d.raised); story.assign(d.story); _seen = day.days; over = false; together = -1.0
	for c in cubs: c.me.queue_free(); c.queue_free()
	cubs.clear()
	for q in d.cubs: var c := add_cub(q.age, q.male, q.name, Vector3(q.x, q.y + 0.05, q.z), q.get("genes", Genes.plain()), int(q.get("dam", 1 if male else 0))); c.me.hunt.food = q.food; c.me.hunt.water = q.get("water", 0.8); c.me.health = q.get("health", 1.0); c.order = int(q.get("order", 0)); c.me.scars = q.get("scars", [])
	lion.scars = d.get("scars", []); if mate: mate.me.scars = d.get("her_scars", Scars.wild(her_age, not male))
	if sister: sister.me.scars = d.get("sis_scars", Scars.wild(sis_age, false))
	apply()
