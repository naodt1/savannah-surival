class_name Cats
extends Herd
## A leopard by itself, or a few cheetahs together. They live off the small game and keep out of the lions' way.
var game: Prey                    # what they are after
var meal: Prey                    # what they have killed
var hunger := randf_range(0.35, 0.8)
var bough := {}                   # the leopard's own branch: where it lies, which way it looks, where the trunk is
var _look := 0.0
signal killed(what: String, of: Prey)
func _make() -> Prey: return Cat.new()
func _ready() -> void:
	if kind == "leopard": bough = world.bough(home)
	super._ready()
func forget() -> void:
	super.forget(); game = null; meal = null
	for m: Cat in members: if m.mode < Cat.CLIMB: m._enter(Cat.REST, randf_range(8.0, 30.0))
func awake_now() -> bool: return Savanna.daylight < 0.5 if kind == "leopard" else Savanna.daylight > 0.4
func _physics_process(dt: float) -> void:
	if meal != null and (not is_instance_valid(meal) or meal.is_queued_for_deletion() or meal.meat <= 0.06 or meal.carrier != null): meal = null
	if game != null and (not is_instance_valid(game) or game.is_queued_for_deletion() or game.down() or game.state == Prey.HELD): _lose()
	super._physics_process(dt); hunger = minf(hunger + dt / 420.0, 1.0)
	if asleep: _lose(); meal = null; return
	_look -= dt
	if _look <= 0.0: _look = 2.0; if raid == null and meal == null and game == null and hunger > 0.55 and awake_now(): game = _choose()
func _lose() -> void:
	if game != null and is_instance_valid(game) and game.herd.fright != null and game.herd.fright in members: game.herd.fright = null
	game = null
## The nearest small animal with no lion about.
func _choose() -> Prey:
	var best: Prey = null; var bd := 135.0 if kind == "cheetah" else 75.0
	for h: Herd in get_tree().get_nodes_in_group("herds"):
		if h.asleep or not h.kind in ["impala", "warthog"] or h.centre.distance_to(centre) > bd + 30.0: continue
		for m in h.members:
			if not m.alive() or m.state != Prey.GRAZE: continue
			var d := m.p2().distance_to(centre) * lerpf(0.8, 1.2, m.fit)
			if d < bd and not lions.any(func(l: Lion) -> bool: return Vector2(l.position.x, l.position.z).distance_to(m.p2()) < 40.0): bd = d; best = m
	return best
func roar_heard(at: Vector3) -> void:
	if raid and centre.distance_to(Vector2(at.x, at.z)) < 55.0:
		for l in lions: if l.position.distance_to(at) < 6.0: for m in members: raid.driven(m, l)
	if not asleep and centre.distance_to(Vector2(at.x, at.z)) < 70.0: for m in members: m.aware = maxf(m.aware, 0.9)
