class_name Crocodile
extends Node3D
## Basks on the bank with its jaws open, slides into the water when you come near, and lunges at whoever wades in.
enum {BASK, SLIDE, SWIM, LUNGE, RETURN}
var world: Savanna
var lions: Array[Lion] = []
var spot := 0.0                     # angle round the waterhole
var state := BASK
var _t := 0.0
var _a := 0.0
var _speed := 0.0
var _swim := 0.0
var _mesh: MeshInstance3D
var _hiss: AudioStreamPlayer3D
signal bit(who: Lion)
func _ready() -> void:
	_mesh = MeshInstance3D.new(); _mesh.mesh = load("res://world/crocodile.res"); add_child(_mesh); _hiss = AudioStreamPlayer3D.new(); _hiss.stream = load("res://audio/hiss.wav"); _hiss.unit_size = 7.0; add_child(_hiss)
	var p := _bank(); position = Vector3(p.x, world.ground(p.x, p.y), p.y); rotation.y = _face(home() - p) + 0.5; _a = spot; _settle(1.0)
func _p() -> Vector2: return Vector2(position.x, position.z)
func _face(d: Vector2) -> float: return atan2(-d.x, -d.y)
var _rest := Vector2.INF
var pool := 0                       # which water it lives in
func home() -> Vector2: return Vector2(Savanna.pools[pool].x, Savanna.pools[pool].y)
func level() -> float: return Savanna.pools[pool].z - Savanna.sunk[pool]
func wide() -> float: return Savanna.pools[pool].w
## The nearest dry bank, looking a little to both sides of its own stretch of shore.
func _bank() -> Vector2:
	if _rest.is_finite(): return _rest
	var best := INF
	for k in 13:
		var a := spot + (k - 6) * 0.13
		for i in 64:
			var q := home() + Vector2.from_angle(a) * (7.0 + i * 0.25) * wide()
			if world.ground(q.x, q.y) - level() > -1.22:
				if i + absi(k - 6) < best: best = i + absi(k - 6); _rest = q
				break
	if not _rest.is_finite(): _rest = home() + Vector2.from_angle(spot) * 11.0 * wide()
	return _rest
static func wet(w: Savanna, p: Vector3) -> bool: var q := Savanna.pool_at(Vector2(p.x, p.z)); return Vector2(p.x, p.z).distance_to(Vector2(q.x, q.y)) < 18.0 * q.w and w.ground(p.x, p.z) - q.z < -1.55
func _physics_process(dt: float) -> void:
	if lions[0].position.distance_squared_to(position) > 40000.0: return      # nobody about
	_t += dt; var near: Lion = null; var d := INF; var prey: Lion = null
	for l in lions:
		var r := l.position.distance_to(position)
		if r < d: d = r; near = l
		if l.position.distance_to(position) < 45.0 and wet(world, l.position) and not (Lion.away and l.side == 0) and l._stagger <= 0.0 and (prey == null or r < prey.position.distance_to(position)): prey = l
	var go := Vector2.ZERO; var sp := 0.0
	match state:
		BASK: if d < 8.5 and not (near.rig.stalk > 0.5 and d > 5.0): state = SLIDE; _t = 0.0; _hiss.play()
		SLIDE: go = home() - _p(); sp = 2.8; if go.length() < 5.0 * wide(): state = SWIM; _t = 0.0
		SWIM:
			_a += dt * 0.14 / wide(); go = home() + Vector2.from_angle(_a) * 4.2 * wide() - _p(); sp = 0.7
			if prey:
				go = Vector2(prey.position.x, prey.position.z) - _p(); sp = 1.7
				if go.length() < 3.6 and _t > 3.0: state = LUNGE; _t = 0.0; _hiss.play()
			elif _t > 45.0 and d > 30.0: state = RETURN
		LUNGE:
			var who := prey if prey else near; go = Vector2(who.position.x, who.position.z) - _p(); sp = 7.5
			if go.length() < 1.9: var away := (Vector2(who.position.x, who.position.z) - home()).normalized(); who.knocked(Vector3(away.x, 0.0, away.y) * 7.5, 0.22, "crocodile"); bit.emit(who); state = SWIM; _t = -4.0
			elif _t > 1.3: state = SWIM; _t = 0.0
		RETURN:
			var b := _bank(); go = b - _p(); sp = 0.9
			if go.length() < 0.7: state = BASK
			elif d < 9.0: state = SLIDE
	if go.length() > 0.1: rotation.y = lerp_angle(rotation.y, _face(go), 1.0 - exp(-(4.0 if sp > 3.0 else 1.3) * dt))
	_speed = move_toward(_speed, sp, dt * (14.0 if state == LUNGE else 2.5)); var f := Vector2(-sin(rotation.y), -cos(rotation.y)) * _speed * dt; position.x += f.x; position.z += f.y; _settle(1.0 - exp(-5.0 * dt))
func _settle(k: float) -> void:
	var lv := level(); var g := world.ground(position.x, position.z); var f := Vector2(-sin(rotation.y), -cos(rotation.y)); var fr := world.ground(position.x + f.x * 1.0, position.z + f.y * 1.0); var bk := world.ground(position.x - f.x * 1.0, position.z - f.y * 1.0)
	var afloat := smoothstep(-1.50, -1.68, g - lv); var y := lerpf(g, maxf(g, lv - 1.80 + (0.22 if state == LUNGE else 0.0)), afloat); position.y = lerpf(position.y, y, k); rotation.x = lerpf(rotation.x, atan2(fr - bk, 2.0) * (1.0 - afloat), k)
	_swim = lerpf(_swim, clampf(_speed * 0.45, 0.0, 1.0), k * 0.4); _mesh.set_instance_shader_parameter("swim", _swim)
