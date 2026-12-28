class_name Crocodile
extends Node3D
## Basks on the bank with its jaws open, slides into the water when you come near, and lunges at whoever wades in; then it rolls.
## The model and its movements are by Animal Animator (see README), made light by build_tools/import_croc.py.
enum {BASK, SLIDE, SWIM, LUNGE, RETURN}
var world: Savanna
var lions: Array[Lion] = []
var spot := 0.0                     # angle round the waterhole
var state := BASK
var _t := 0.0
var _a := 0.0
var _speed := 0.0
var _roll := 0.0                    # seconds of rolling still to come, after a bite
var _afloat := 0.0
var _body: Node3D; var _anim: AnimationPlayer; var _doing := ""; var _wake := 0.0
const LONG := 4.15                  # metres from snout to tail for a scale of 1
var _hiss: AudioStreamPlayer3D
signal bit(who: Lion)
func _ready() -> void:
	_body = load("res://world/crocodile.glb").instantiate(); _body.rotation.y = PI; _body.scale = Vector3.ONE * LONG * (0.80 + 0.28 * fposmod(spot * 7.31 + pool * 0.37, 1.0)); add_child(_body); _anim = _body.get_node("AnimationPlayer"); _anim.playback_default_blend_time = 0.4
	for a in ["Idle_Bask_Gape", "Idle_Blink_Nictitating", "Swim", "Walk_HighWalk", "Death_Roll"]: _anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for m: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 260.0 if m.name == "Hide" else 40.0; m.extra_cull_margin = 0.6; if m.name != "Hide": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hiss = AudioStreamPlayer3D.new(); _hiss.stream = load("res://audio/hiss.wav"); _hiss.unit_size = 7.0; add_child(_hiss)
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
	var seen := lions[0].position.distance_squared_to(position) < 40000.0; if _anim.active != seen: _anim.active = seen
	if not seen: return      # nobody about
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
			if go.length() < 1.9: var away := (Vector2(who.position.x, who.position.z) - home()).normalized(); who.knocked(Vector3(away.x, 0.0, away.y) * 7.5, 0.22, "crocodile"); bit.emit(who); state = SWIM; _t = -4.0; _roll = 2.6
			elif _t > 1.3: state = SWIM; _t = 0.0
		RETURN:
			var b := _bank(); go = b - _p(); sp = 0.9
			if go.length() < 0.7: state = BASK
			elif d < 9.0: state = SLIDE
	if go.length() > 0.1: rotation.y = lerp_angle(rotation.y, _face(go), 1.0 - exp(-(4.0 if sp > 3.0 else 1.3) * dt))
	_speed = move_toward(_speed, sp, dt * (14.0 if state == LUNGE else 2.5)); var f := Vector2(-sin(rotation.y), -cos(rotation.y)) * _speed * dt; position.x += f.x; position.z += f.y; _settle(1.0 - exp(-5.0 * dt))
func _settle(k: float) -> void:
	var lv := level(); var g := world.ground(position.x, position.z); var f := Vector2(-sin(rotation.y), -cos(rotation.y)); var fr := world.ground(position.x + f.x * 1.0, position.z + f.y * 1.0); var bk := world.ground(position.x - f.x * 1.0, position.z - f.y * 1.0)
	var deep := 0.176 * _body.scale.x; var swims := lv - 1.38 - deep + (0.25 if state == LUNGE else 0.0)      # back and eyes just above the water
	var afloat := smoothstep(0.24, 0.46, lv - 1.38 - g); _afloat = afloat; var y := lerpf(g, maxf(g - 0.075 * _body.scale.x, swims), afloat);      # legs folded, it lies on the mud where it is shallow
	position.y = lerpf(position.y, y, k); rotation.x = lerpf(rotation.x, atan2(fr - bk, 2.0) * (1.0 - afloat), k)
	_act()
## Which movement, and how fast.
func _act() -> void:
	var dt := get_physics_process_delta_time(); var a := "Idle_Bask_Gape"; var v := 1.0; _roll = maxf(_roll - dt, 0.0); _wake -= dt
	if state == LUNGE: a = "Bite_Lunge"; v = 1.5
	elif _roll > 0.0 and _afloat > 0.5: a = "Death_Roll"; v = 1.5
	elif _afloat > 0.5: a = "Swim"; v = clampf(_speed * 0.75, 0.35, 2.2)
	elif _speed > 0.12: a = "Walk_HighWalk"; v = clampf(_speed / 0.55, 0.6, 3.2)
	elif lions[0].position.distance_squared_to(position) < 400.0 or fposmod(spot * 3.7, 1.0) < 0.3: a = "Idle_Blink_Nictitating"      # it shuts its mouth and watches you
	if a != _doing:
		_doing = a; _anim.play(a, 0.12 if a == "Bite_Lunge" else 0.4); if a == "Bite_Lunge": _anim.seek(0.35)
		elif a.begins_with("Idle"): _anim.seek(fposmod(spot * 2.3, 6.0))
	_anim.speed_scale = v
	if _wake <= 0.0 and _afloat > 0.5 and (state == LUNGE or _roll > 0.0): _wake = 0.16; Ripples.step(position + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)), 1.0, 2.0, -global_basis.z * _speed)
