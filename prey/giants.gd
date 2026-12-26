class_name Giants
extends Herd
## Elephants and rhinos. They do not run from lions: they gather round their young, warn, and then they come.
var anger := 0.0
var near: Lion                    # the lion they mind most
var gap := INF                    # how close it is to the nearest of them
var guard: Giant                  # the one charging now
var _cool := 0.0
var _dest := Vector2.INF          # elephants walk far between feeding places
signal warned(kind: String)
func _make() -> Prey: return Giant.new()
func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if asleep: anger = 0.0; guard = null; near = null; gap = INF; return
	_cool -= dt
	if guard != null and (not is_instance_valid(guard) or guard.state != Prey.CHARGE): guard = null; _cool = randf_range(4.0, 7.0)
	if Engine.get_physics_frames() % 6 != get_index() % 6: return
	var step := 0.1; var by: Giant = null; near = null; gap = INF; var calf := false; var held := false
	for l in lions:
		if l.health <= 0.0 or not l.visible or Lion.away and l.side == 0: continue
		var lp := Vector2(l.position.x, l.position.z); if lp.distance_to(centre) > 90.0: continue
		for m: Giant in members:
			if not m.alive(): continue
			held = held or m.state == Prey.HELD; var d := m.p2().distance_to(lp); if m.young and d < 16.0: calf = true
			if d < gap: gap = d; near = l
	if near != null:
		var bd := INF
		for m: Giant in members: if m.alive() and not m.young and m.state != Prey.HELD: var d := m.position.distance_to(near.position); if d < bd: bd = d; by = m
	# elephants see and smell him from far off; a rhino is nearly blind, but nothing that runs escapes its ears
	var zone := 30.0 if kind == "elephant" else 24.0
	if near != null and kind == "rhino": zone = 26.0 if near.speed > 2.2 else 15.0 if near.speed > 0.4 else 9.0
	if near != null and (near.rig.stalk > 0.5 or near.pose > 0) and not held: zone *= 0.55
	if held: anger = 1.0; _cool = minf(_cool, 0.4)
	elif near != null and gap < zone: anger = minf(anger + step * lerpf(0.05, 0.42, 1.0 - gap / zone) * (1.7 if calf else 1.0) * (3.5 if near.speed > 5.0 else 1.0), 1.0)
	else: anger = maxf(anger - step * 0.07, 0.0)
	if by != null and guard == null and _cool <= 0.0 and anger > 0.42 and (gap < zone or held):
		guard = by; by.go(near, not held and (near.cam == null or anger < 0.72)); if by.bluff and near.cam != null: warned.emit(kind)
func forget() -> void: super.forget(); anger = 0.0; guard = null; near = null; gap = INF; _cool = 0.0; _dest = Vector2.INF
func roar_heard(at: Vector3) -> void:
	if not asleep and centre.distance_to(Vector2(at.x, at.z)) < 60.0: anger = minf(anger + 0.15, 1.0)
func alarm(_from: Prey, _lag := 0.05) -> void: anger = 1.0
func rescue(_victim: Prey) -> bool: anger = 1.0; return true
func _move_on() -> void:
	_stay = randf_range(45.0, 120.0) if kind == "elephant" else randf_range(90.0, 200.0)
	if kind != "elephant": super._move_on(); _stay = randf_range(90.0, 200.0); return
	if not _dest.is_finite() or centre.distance_to(_dest) < 30.0:
		for i in 12:
			_dest = home + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 260.0); if randf() < 0.75: _dest += near_water(_dest)
			if Savanna.inside(_dest, 110.0) and Savanna.pool_dist(_dest) > 24.0 and _dest.distance_to(Savanna.DEN) > 110.0: break
	anchor = centre + (_dest - centre).limit_length(randf_range(35.0, 70.0))
	if anchor.distance_to(Savanna.DEN) < 80.0: anchor = Savanna.DEN + (anchor - Savanna.DEN).normalized() * 95.0
