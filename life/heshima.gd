class_name Heshima
extends Node
## Heshima is Swahili for respect. It is earned by what he lives through himself, and it can be spent. Badges mark what was done once and for all.
const SKIP := 50                  # what half a year of skipped time costs
const KILLS := {impala = 8, warthog = 8, hyena = 10, cattle = 10, wildebeest = 12, zebra = 14, leopard = 22, cheetah = 22, buffalo = 30, giraffe = 36, rhino = 45, elephant = 60}
const FOUND := 10
const RANKS := [[0, "Newcomer"], [100, "Known"], [300, "Respected"], [700, "Honoured"], [1500, "Feared by rivals"], [3000, "Legend of the plains"]]
## [id, name, what it takes, drawing, Heshima it gives]
const BADGES := [["blood", "First kill", "Make your first kill", "claw", 15], ["hunter", "Skilled hunter", "Make 25 kills", "food", 40], ["giant", "Big game hunter", "Kill a buffalo, giraffe, rhino or elephant", "horns", 40], ["together", "Team hunter", "Help with 5 kills", "paws", 25],
	["taste", "Six kinds of prey", "Kill 6 kinds of animal", "hoof", 40], ["rain", "Rain hunter", "Make a kill in the rain", "rain", 25], ["night", "Night hunter", "Make 5 kills in the dark", "moon", 30], ["fight", "Fight winner", "Beat rival lions in a fight", "rival", 25],
	["land", "First land won", "Take the land of another pride", "flag", 40], ["three", "Three lands won", "Take 3 lands", "flags", 60], ["park", "Ruler of the park", "Hold every land in the park", "crown", 200], ["wild", "Ruler of the wild land", "Hold the wild land too", "tree", 200],
	["guard", "Home defender", "Drive off strange males", "shield", 30], ["curious", "Explorer", "Find 8 places", "compass", 25], ["corner", "Every place found", "Find every place", "pin", 100], ["litter", "First cubs", "Have cubs", "cub", 20],
	["raised", "First cub raised", "Raise a cub until it is grown", "paw", 30], ["line", "Ten cubs raised", "Raise 10 cubs", "cubs", 80], ["heir", "Next generation", "Live on as a son or daughter", "sunrise", 40], ["drought", "Drought survivor", "Live through a drought", "sun", 60],
	["camp", "Camp raider", "Empty the tourist camp", "tent", 25], ["thief", "Sausage thief", "Steal the camp's sausages", "sausage", 15], ["old", "Ten years old", "Reach 10 years of age", "hourglass", 40], ["king", "1000 Heshima", "Earn 1000 Heshima in all", "star", 50],
	["mob", "Hyena fighter", "Drive off hyenas that ring and bite you", "hyena", 30], ["friend", "Protector of people", "Save people from hyenas or a leopard", "family", 40]]
signal gained(n: int, why: String)
signal badge(b: Array)
signal rose(title: String)
var M: Node
var points := 0                   # what he has now
var total := 0                    # all he ever earned
var badges := {}                  # id -> the day it was earned
var n := {}                       # counts of what was done
var kinds := {}                   # animals killed so far
var last: Array = []              # the newest first: [what for, how much]
var _quiet := false
var _dry := 0.0; var _day := -1.0; var _raids := 0; var _stolen := false; var _fought := {}

func _ready() -> void:
	M.lion.hunt.felled.connect(_kill)
	for q: Mate in [M.mate, M.sister]: if q: q.me.hunt.felled.connect(_theirs.bind(q))
	M.life.born.connect(func(k: int) -> void: did("litters"); add(10, "%d cubs born" % k))
	M.life.grown.connect(func(nm: String) -> void: did("raised"); add(30, "%s is grown" % nm))
	M.life.passed_on.connect(func() -> void: did("heirs"))
	if M.prides.is_inside_tree():
		M.prides.clash.connect(func(p: Pride) -> void: _fought[p] = true)
		M.prides.beat.connect(_beat); M.prides.took.connect(_took)
		M.prides.slew.connect(func(own: bool) -> void: add(15 if own else 5, "rival killed"))
		M.realm.crown.connect(func(all: bool) -> void: give("wild" if all else "park"))
func rescued(kind: String) -> void: add(35, "people saved from %s" % ("a leopard" if kind == "leopard" else "hyenas")); did("saved")
func stood(hurt: bool) -> void: add(20 if hurt else 8, "hyenas driven off"); if hurt: did("mobs")
func has(id: String) -> bool: return badges.has(id)
func can_skip() -> bool: return points >= SKIP
func rank() -> int:
	var r := 0; for i in RANKS.size(): if total >= RANKS[i][0]: r = i
	return r
func did(k: String, by := 1) -> void: n[k] = int(n.get(k, 0)) + by; check()
func spend(x: int, why: String) -> void: points = maxi(points - x, 0); _log(why, -x); gained.emit(-x, why)
func _log(why: String, x: int) -> void: last.push_front([why, x]); last.resize(mini(last.size(), 9))
## Nothing is earned in time he did not live through himself.
func add(x: int, why: String) -> void:
	if _quiet or M.life.leaping or M.life.over: return
	_put(x, why)
func _put(x: int, why: String) -> void:
	var r := rank(); points += x; total += x; _log(why, x); gained.emit(x, why); if rank() > r: rose.emit(RANKS[rank()][1])
	if total >= 1000: give("king")
func give(id: String) -> void:
	if badges.has(id): return
	badges[id] = M.day.days
	for b in BADGES: if b[0] == id and not _quiet: badge.emit(b); _put(b[4], "badge " + b[1])
func check() -> void:
	var c := func(k: String) -> int: return int(n.get(k, 0))
	for q in [["blood", c.call("kills") >= 1], ["hunter", c.call("kills") >= 25], ["giant", c.call("big") >= 1], ["together", c.call("assists") >= 5], ["taste", kinds.size() >= 6], ["rain", c.call("wet") >= 1], ["night", c.call("dark") >= 5], ["fight", c.call("beaten") >= 1], ["land", c.call("lands") >= 1], ["three", c.call("lands") >= 3],
		["guard", c.call("strangers") >= 1], ["curious", c.call("places") >= 8], ["corner", c.call("places") >= Savanna.PLACES.size()], ["litter", c.call("litters") >= 1], ["raised", c.call("raised") >= 1], ["line", c.call("raised") >= 10], ["heir", c.call("heirs") >= 1], ["drought", c.call("droughts") >= 1], ["mob", c.call("mobs") >= 1], ["friend", c.call("saved") >= 1], ["camp", c.call("raids") >= 1], ["thief", c.call("thefts") >= 1], ["old", M.life.age >= 10.0]]:
		if q[1]: give(q[0])

# ---------------------------------------------------------------- what earns it
func _worth(m: Prey) -> int: return ceili(KILLS.get(m.kind, 8) * (0.5 if m.young else 1.0))
func _kill(m: Prey, lead: bool) -> void:
	if not is_instance_valid(m) or m.has_meta("told"): return
	m.set_meta("told", true); if not lead: _assist(m); return
	kinds[m.kind] = true; if m.kind in ["buffalo", "giraffe", "rhino", "elephant"]: n.big = int(n.get("big", 0)) + 1
	if Weather.rain > 0.12: n.wet = int(n.get("wet", 0)) + 1
	if Savanna.daylight < 0.25: n.dark = int(n.get("dark", 0)) + 1
	add(_worth(m), m.title().to_lower()); did("kills"); if M.lion.hunt.clean: add(ceili(_worth(m) * 0.3), "brought down in one leap")
func _assist(m: Prey) -> void: add(ceili(_worth(m) * 0.5), "helped with %s" % m.title().to_lower()); did("assists")
## A lioness has the kill: it counts for him too if he was there and took part.
func _theirs(m: Prey, lead: bool, by: Mate) -> void:
	if not lead or by.own or not is_instance_valid(m) or m.has_meta("told") or m.position.distance_to(M.lion.position) > 45.0: return
	m.set_meta("told", true); _assist(m)
func _beat(p: Pride) -> void:
	var fought := _fought.has(p); _fought.erase(p)
	if p.nomads: add(30 if fought else 12, "strangers driven off"); did("strangers")
	elif fought: add(20, "%s beaten" % p.name)
	if fought: did("beaten")
func _took(p: Pride) -> void:
	if _fought.has(p): _beat(p)      # the last male fell in the fight
	add(30 + 10 * p.rank, "land of the %s" % p.name); did("lands")
func found(nm: String) -> void: add(FOUND, nm); did("places")
func _physics_process(_dt: float) -> void:
	if Engine.get_physics_frames() % 30 or M.life.over: return
	var d: float = M.day.days; var gone := d - _day if _day >= 0.0 else 0.0; _day = d
	if M.camp.raids > _raids: add(15, "camp emptied"); did("raids")
	if M.camp.stolen and not _stolen: add(5, "sausages"); did("thefts")
	_raids = M.camp.raids; _stolen = M.camp.stolen
	if M.weather.drought(d): if gone < 0.05: _dry += maxf(gone, 0.0)
	elif _dry > 0.0: var long := _dry > 0.4; _dry = 0.0; if long: add(40, "drought survived"); did("droughts")
	if M.life.age >= 10.0: give("old")

# ---------------------------------------------------------------- a new life, saving and loading
func begin() -> void: from_dict({points = 0})
func to_dict() -> Dictionary: return {points = points, total = total, badges = badges, n = n, kinds = kinds.keys(), last = last, dry = _dry}
func from_dict(d: Dictionary) -> void:
	points = int(d.get("points", 0)); total = int(d.get("total", 0)); badges = d.get("badges", {}).duplicate(); last = d.get("last", []).duplicate(true); _dry = d.get("dry", 0.0); _day = M.day.days; _raids = M.camp.raids; _stolen = M.camp.stolen; _fought.clear(); n = {}; kinds = {}
	for k in d.get("n", {}): n[k] = int(d.n[k])
	for k in d.get("kinds", []): kinds[k] = true
	for q in last: q[1] = int(q[1])
	if d.is_empty(): _look_back()
## A save from before there was any Heshima: what he has done until now counts.
func _look_back() -> void:
	var kills: Dictionary = M.lion.hunt.kills; var k := 0
	for q: String in kills: k += kills[q]; kinds[q] = true; total += kills[q] * int(KILLS.get(q, 8)); if q in ["buffalo", "giraffe", "rhino", "elephant"]: n.big = 1
	n.kills = k; n.places = M.hud.known.size(); n.raised = M.life.raised; n.litters = int(M.life.raised + M.life.cubs.size() > 0); n.heirs = M.life.generation - 1; n.raids = M.camp.raids
	n.lands = maxi(M.realm.held() - 1, 0) if M.prides.is_inside_tree() else 0; n.beaten = n.lands; total += n.places * FOUND + n.lands * 50 + n.raised * 30; points = mini(total, 200)
	_quiet = true; check(); if M.prides.is_inside_tree(): if M.realm.crowned: give("park"); if M.realm.beyond: give("wild")
	if total >= 1000: give("king")
	_quiet = false; if total > 0: _log("your life until now", points)
