class_name Lion
extends CharacterBody3D
## Player lion: momentum, turning circles, stamina and actions. The look of the movement lives in LionRig.

const WALK := 1.75        # a brisk walk, m/s
const TROT := 4.2         # he can trot all day, and gets his breath back as he goes
const LOPE := 8.2         # the easy run for long ways, about 30 km/h
const GALLOP := 14.6      # about 53 km/h
const STALK := 1.0
const GRAVITY := 16.0

var heading := 0.0
var speed := 0.0
var yaw_rate := 0.0
var stamina := 1.0
var mind: Node            # the Cub that steers it, if it is one
var health := 1.0          # of a lioness or cub; the player's own is kept in Life
var size := 1.0
var pace := 1.0           # small legs, slower lion
var vigour := 1.0         # age and wounds
var cub := false
var held := false         # the story has the reins
var greet := Vector3.ZERO # rubbing heads with someone in this direction
var cuddle: Lion          # cheek to cheek with this one, see Family
var years := 5.0          # cubs and the young have voices of their own
var menu := false         # the mouse is choosing from the wheel, not hunting
signal hurt(harm: float)
signal swiped
## Its build, coat, mane and fur.
var genes: Dictionary: 
	get: return rig.genes
	set(g): rig.genes = g
var scars: Array = []     # see Scars
var milk := 1.0           # a nursing mother needs more of everything
var side := 0             # 0 your family, otherwise the pride it belongs to
static var away := false  # the player flies the drone: nobody touches the family until he is back
var last_foe := ""; var foe_at := -100000      # who hit it last, and when
func beaten_by() -> String: return last_foe if Time.get_ticks_msec() - foe_at < 45000 else ""
## Hit by another lion.
func struck(push: Vector3, harm: float, by: String, teeth := false) -> void:
	if away and side == 0: return
	harm /= Genes.guard(rig.genes, male); if cam == null and side == 0: harm *= Options.harm()
	last_foe = by; foe_at = Time.get_ticks_msec(); hurt.emit(harm); if cam == null: health -= harm
	_hush(); growl("snarl", 1.0); if hunt.state != Hunt.NONE: hunt.let_go()
	pose = 0; if randf() < 0.55 or push != Vector3.ZERO: Scars.blow(self, "teeth" if teeth else "lion", harm, -(global_basis.inverse() * push) if push != Vector3.ZERO else Vector3(0, 0, 1.0 if teeth else -1.0))
	if push != Vector3.ZERO: _shove = push; _stagger = maxf(_stagger, 0.22); speed *= 0.6
## A hyena has got hold of a leg for a moment.
func bitten(harm: float, push: Vector3) -> void:
	if away and side == 0: return
	harm /= Genes.guard(rig.genes, male); last_foe = "hyenas"; foe_at = Time.get_ticks_msec(); hurt.emit(harm); if cam == null: health -= harm
	if randf() < 0.3: Scars.blow(self, "hyena", harm, Vector3.ZERO)
	growl("snarl", 0.0); if hunt.state != Hunt.NONE and hunt.state != Hunt.HOLD: hunt.let_go()
	_shove = push; _stagger = maxf(_stagger, 0.12); speed *= 0.75; pose = 0
## His paw comes down on a hyena or a cat that is in front of him.
func _cuff() -> void:
	await get_tree().create_timer(LionRig.SWIPE_HITS, false).timeout
	if _stagger > 0.3 or hunt.state != Hunt.NONE: return
	var f := Vector2(-sin(heading), -cos(heading)); var here := Vector2(position.x, position.z); var best: Prey = null; var bd := 2.7 * size
	for h: Herd in get_tree().get_nodes_in_group("herds"):
		if h.asleep or not (h is Clan or h is Cats) or h.centre.distance_to(here) > 90.0: continue
		for m in h.members: var v := m.p2() - here; var d := v.length(); if m.alive() and d < bd and (f.dot(v / maxf(d, 0.01)) > 0.2 or d < 0.8): bd = d; best = m
	var ring := Clan.mobbing(self)
	if ring and best == null and ring.swept(here, f): growl("snarl", 1.0)
	if best: best.cuffed(self, 0.42 * vigour * Genes.strike(rig.genes, male) * randf_range(0.8, 1.25))
var fight: Fight          # what he does against other lions
var jogging := false
var male := true
var winded := false
var flat_out := false      # running for all he is worth, not just covering ground
var _rush := 0.0
## A run is an easy one, until there is something to catch or to get away from.
## People and cars that run from him, by who looks after them: he goes flat out after these too.
static var runners := {}
## He runs straight at this place.
func rushing(p: Vector2, reach: float) -> bool:
	var v := p - Vector2(position.x, position.z); var d := v.length(); return speed > 5.5 and d < reach and Vector2(-sin(heading), -cos(heading)).dot(v / maxf(d, 0.1)) > lerpf(0.4, 0.9, smoothstep(4.0, 35.0, d))
func _in_earnest(dt: float) -> bool:
	if cam == null: return not auto.get("easy", false)
	if lock != null or springing or auto.get("flat", false): return true
	_rush -= dt
	if Engine.get_physics_frames() % 10 == 0:
		var here := Vector2(position.x, position.z); var fwd := Vector2(-sin(heading), -cos(heading))
		for h: Herd in get_tree().get_nodes_in_group("herds"):
			if h.centre.distance_to(here) > 110.0: continue
			for m in h.members:
				if m.down(): continue
				var v: Vector2 = m.p2() - here; var d := v.length()
				if d < 28.0 and fwd.dot(v / maxf(d, 0.1)) > 0.5 or m.state == Prey.CHARGE and d < 40.0: _rush = 1.5
		for l: Array in runners.values(): for q: Vector2 in l: if q.distance_to(here) < 55.0 and fwd.dot((q - here).normalized()) > 0.4: _rush = 1.5
		var p: Prides = get_tree().get_first_node_in_group("prides")
		if p and p.hostile() and p.rival_near(position, 40.0): _rush = 1.5
	return _rush > 0.0
var sneak := 1.0          # lionesses are noticed later
var pose := 0             # 0 up, 1 sitting, 2 lying
var auto := {}            # scripted input, used by the test runner
var cam: LionCamera
var rig: LionRig
var hunt: Hunt
var lock: Prey             # the animal being hunted; steering, camera and the lioness all follow it
var quarry: Prey           # aimed at in mid-pounce
var _lunge := false
var springing := false     # in a deliberate leap
var leapt := false         # with a run up, onto an animal
var _stagger := 0.0
var _shove := Vector3.ZERO
var _air_time := 0.0
var _crouch := -1.0
var _fall := 0.0
var _sfx := {}

func _ready() -> void:
	add_to_group("lions"); collision_layer = 4; collision_mask = 3
	floor_max_angle = deg_to_rad(48); floor_snap_length = 0.45
	for z in [-0.42, 0.34]:
		var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.24; s.height = 1.0
		c.shape = s; c.position = Vector3(0, 0.5, z); add_child(c)
	rig = LionRig.new(); rig.ground_probe = probe; add_child(rig)
	rig.paw_landed.connect(_on_paw)
	_voice = AudioStreamPlayer3D.new(); _voice.position = Vector3(0, 0.9, -0.9); add_child(_voice)
	for n in ["roar1", "roar2", "roar3", "bout", "snarl1", "snarl2", "growl", "step1", "step2", "step3", "step4", "step5", "step6", "step_grass1", "step_grass2", "step_grass3", "step_grass4", "step_grass5", "step_grass6"]:
		var p := AudioStreamPlayer3D.new(); p.stream = load("res://audio/%s.wav" % n); p.unit_size = 40.0 if n.begins_with("roar") or n == "bout" else 9.0 if n.begins_with("snarl") else 4.0; p.max_polyphony = 2 if n.begins_with("step") else 1; p.max_db = 3.0
		p.position = Vector3(0, 0.9, -0.9) if not n.begins_with("step") else Vector3.ZERO; add_child(p); _sfx[n] = p
	for n in [["out", 4], ["in", 3]]:
		var takes := AudioStreamRandomizer.new(); takes.random_pitch = 1.07; takes.random_volume_offset_db = 1.5
		for i in int(n[1]): takes.add_stream(-1, load("res://audio/breath_%s%d.wav" % [n[0], i + 1]))
		var p := AudioStreamPlayer3D.new(); p.stream = takes; p.unit_size = 4.0; p.max_polyphony = 2; p.max_db = 3.0; p.position = Vector3(0, 0.9, -0.9); add_child(p); _sfx["breath_" + str(n[0])] = p
	rig.breathed.connect(_on_breath)
	heading = rotation.y; hunt = Hunt.new(); hunt.lion = self; add_child(hunt); fight = Fight.new(); fight.me = self; add_child(fight)

func set_size(s: float) -> void:
	if absf(s - size) < 0.002: return
	size = s; pace = lerpf(0.42, 1.0, clampf((s / (1.0 if male else 0.93) - 0.3) / 0.7, 0.0, 1.0)); rig.scale = Vector3.ONE * s; rig.size = s; var i := 0
	for c in get_children():
		if c is CollisionShape3D: (c.shape as CapsuleShape3D).height = 1.0 * s; c.shape.radius = 0.24 * s; c.position = Vector3(0, 0.5 * s, [-0.42, 0.34][i] * s); i += 1
var voice := 1.0          # pitch: a lioness is a little higher
## A short low moan, the call lions use to find each other. False if his mouth is busy.
func moan() -> bool:
	if rig.is_roaring() or _voice.playing or hunt.state != Hunt.NONE and hunt.state != Hunt.CARRY: return false
	_voice.stream = load("res://audio/family.wav"); _voice.pitch_scale = randf_range(0.97, 1.03); _voice.unit_size = 14.0; _voice.play(); return true
func answer(pitch: float) -> void: _voice.stream = load("res://audio/call.wav"); _voice.pitch_scale = pitch * randf_range(0.95, 1.05); _voice.unit_size = 12.0; _voice.play()
var _voice: AudioStreamPlayer3D
func growl(kind: String, db := 0.0) -> void:
	var p: AudioStreamPlayer3D = _sfx[kind if kind == "growl" else "snarl%d" % randi_range(1, 2)]
	if p.playing: return
	p.pitch_scale = voice * randf_range(0.93, 1.07); p.volume_db = db; p.play(); if kind == "snarl": rig.snarl = 1.0
var _bout: Tween
## Standing still he gives the full bout of roars; on the move, a single one.
func _roar_now(still: bool) -> void:
	var q := _roar_of(still); var n: String = q[0]; var rate: float = q[1]
	if not rig.roar(n, rate): return
	if _bout: _bout.kill()
	_loud = _throat(n); _loud.unit_size = q[3]; _loud.volume_db = q[2]; _loud.pitch_scale = rate; _loud.play(); get_tree().call_group("kin", "roared", self, still)
	if years < GROWN: return      # nobody runs from a cub
	get_tree().create_timer(LionRig.ROARS[n].hit / rate).timeout.connect(func() -> void: if rig.is_roaring(): get_tree().call_group("herds", "roar_heard", global_position); get_tree().call_group("prides", "roar_from", self); get_tree().call_group("voices", "roar", global_position, self); if cam: get_tree().call_group("people", "roar_heard", global_position))
func _hush() -> void:
	if _loud == null or not _loud.playing or _loud.stream.get_length() < 5.0 or not rig.is_roaring(): return
	rig.stop_roar(); _bout = create_tween(); _bout.tween_property(_loud, "volume_db", -50.0, 0.5); _bout.tween_callback(_loud.stop)
var _loud: AudioStreamPlayer3D
const HALF := 0.9; const GROWN := 2.4      # years: until then he squeaks, and until then his voice breaks
## Which recording, how high, how loud and how far it carries. A cub squeaks; at a year the voice breaks; only a grown lion has a real roar, and a lioness has her own.
func _roar_of(still: bool) -> Array:
	var own := 1.0 if cam else 1.0 + (absi(hash(str(get_meta("called", "")))) % 9 - 4) * 0.012
	if years < HALF: var k := years / HALF; return ["cub_roar%d" % randi_range(1, 4), lerpf(1.24, 0.9, k) * own * randf_range(0.96, 1.05), lerpf(-7.0, -2.0, k), lerpf(8.0, 14.0, k)]
	if years < GROWN: var k := (years - HALF) / (GROWN - HALF); return ["young_roar%d" % randi_range(1, 4), lerpf(1.32, 1.0, k) * own * randf_range(0.97, 1.04), lerpf(-5.0, -1.0, k), lerpf(14.0, 30.0, k)]
	if not male: return ["she_bout%d" % randi_range(1, 2) if still else "she_roar%d" % randi_range(1, 4), voice / 1.16 * own, -1.0, 34.0]
	return ["bout" if still else "roar%d" % randi_range(1, 3), own, 0.0, 40.0]
## The others get their players when they first need them.
func _throat(n: String) -> AudioStreamPlayer3D:
	if not _sfx.has(n): var p := AudioStreamPlayer3D.new(); p.stream = load("res://audio/%s.wav" % n); p.max_db = 3.0; p.position = Vector3(0, 0.9, -0.9) * size; add_child(p); _sfx[n] = p
	return _sfx[n]
## A low contented hum; the small ones mew.
func purr() -> void:
	if rig.is_roaring() or _voice.playing: return
	var small := years < HALF; _voice.stream = load("res://audio/%s.wav" % ("mew%d" % randi_range(2, 3) if small else "hum%d" % randi_range(1, 3))); _voice.pitch_scale = (lerpf(1.15, 0.9, years / HALF) if small else clampf(voice, 0.95, 1.3)) * randf_range(0.95, 1.05); _voice.unit_size = 6.0; _voice.play()

## Horned or shaken off: lose the grip, get thrown, take a moment to recover.
func knocked(push: Vector3, harm := 0.04, by := "") -> void:
	if away and side == 0: return
	if by != "": Scars.blow(self, by, harm, Vector3.ZERO)
	hurt.emit(harm); _hush(); growl("snarl", 2.0); hunt.let_go(); _shove = push; _stagger = 1.1; speed = 0.0; velocity.y = 3.4; floor_snap_length = 0.0; stamina = minf(stamina, 0.45); springing = false; pose = 0; _breathe(true, -3.0)

## Lock the animal nearest the middle of the view. On the one already locked, let go.
func toggle_lock() -> void:
	var aim := cam.aim() if cam else -global_basis.z; var a := Vector2(aim.x, aim.z).normalized(); var best: Prey = null; var bs := INF
	for h: Herd in get_tree().get_nodes_in_group("herds"):
		for m in h.members:
			if m.down() and m.meat <= 0.0: continue
			var v := m.p2() - Vector2(position.x, position.z); var d := v.length(); var off := absf(a.angle_to(v))
			if d > 150.0 or off > 0.7 and d > 6.0: continue
			var s := off * 60.0 + d * 0.35
			if s < bs: bs = s; best = m
	lock = null if best == lock else best
func _check_lock() -> void:
	if lock != null and (not is_instance_valid(lock) or lock.is_queued_for_deletion() or lock.down() and lock.meat <= 0.0 or lock.position.distance_to(position) > 190.0): lock = null
## Spring at an animal a few metres ahead.
func lunge(m: Prey) -> void: quarry = m; _lunge = true

func probe(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, global_position.y + 0.75, p.z), Vector3(p.x, global_position.y - 3.0, p.z), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r if r else {position = Vector3(p.x, global_position.y, p.z), normal = Vector3.UP}

func set_male(on: bool) -> void:
	male = on; rig.set_mane(on)

func _pressed(a: String) -> bool:
	if not auto.is_empty(): return auto.get(a, false)
	if held or menu and a in ["attack", "lock"]: return false
	if a == "sprint" and Options.v.run_once or a == "stalk" and Options.v.stalk_once: return _latched(a)
	return Input.is_action_pressed(a)
## Press once to start, once more to stop. Running also stops when he does, and one ends the other.
var _on := {}
func _latched(a: String) -> bool:
	if Input.is_action_just_pressed(a): _on[a] = not _on.get(a, false); _on["stalk" if a == "sprint" else "sprint"] = false
	if a == "sprint" and Input.get_vector("left", "right", "forward", "back", 0.18).length() < 0.3: _on[a] = false
	return _on.get(a, false)
func _just(a: String) -> bool:
	if not auto.is_empty():
		var v: bool = auto.get(a, false); auto.erase(a); return v
	return not held and not (menu and a in ["attack", "lock"]) and Input.is_action_just_pressed(a)

var _safe := Vector3.ZERO
var _course := 0.0
var _stuck := 0.0          # locked on and walking into something: after a moment, go round it
var _round := 0.0
var _way := 1.0
var _wedge := 0.0; var _wedge_at := Vector3.ZERO; var _climb := 0.0; var _tries := 0; var _tries_at := Vector3.ZERO      # pushing on without getting anywhere, and the scramble that ends it
func _physics_process(dt: float) -> void:
	# never lose the lion: fall back to the last good footing
	var at2 := Vector2(global_position.x, global_position.z); if not Savanna.inside(at2, -2.5): at2 = Savanna.keep(at2, 2.0); global_position = Vector3(at2.x, hunt.herds()[0].world.ground(at2.x, at2.y) + 0.3, at2.y); velocity = Vector3.ZERO
	if not global_position.is_finite() or global_position.y < _safe.y - 25.0: global_position = _safe + Vector3.UP * 0.3; velocity = Vector3.ZERO; speed = 0.0; rig.reset_pose()
	elif is_on_floor(): _safe = global_position
	_check_lock()
	if _just("lock"): toggle_lock()
	var stick := Vector2(auto.get("x", 0.0), auto.get("y", 0.0)) if not auto.is_empty() else Input.get_vector("left", "right", "forward", "back", 0.18)
	if held: stick = Vector2.ZERO
	_stagger -= dt
	if _stagger > 0.0: stick = Vector2.ZERO
	var amount := minf(stick.length(), 1.0)
	var stalking := _pressed("stalk"); 
	if _just("jog"): jogging = not jogging
	if _just("rest"): pose = (pose + 1) % 3
	if amount > 0.1 or not is_on_floor(): pose = 0
	rig.sit = move_toward(rig.sit, 1.0 if pose == 1 else 0.0, dt * 1.1); rig.lie = move_toward(rig.lie, 1.0 if pose == 2 else 0.0, dt * 0.9)
	var attack := _just("attack") and _stagger <= 0.0
	if fight.step(dt, attack, _pressed("attack")):                  # wrestling, thrown over, teeth in another: the fight moves him
		velocity.x += _shove.x; velocity.z += _shove.z; _shove = _shove.lerp(Vector3.ZERO, 1.0 - exp(-4.2 * dt)); velocity.y = -1.0 if is_on_floor() else velocity.y - GRAVITY * dt; move_and_slide(); speed = 0.0; yaw_rate = 0.0; _air_time = 0.0; _crouch = -1.0; springing = false; floor_snap_length = 0.45
		if fight.state == Fight.BITE: hunt.push_out()
		if rig.is_roaring(): _hush()
		_just("jump"); _just("carry"); _just("roar"); _just("rest"); rig.speed = Vector2(velocity.x, velocity.z).length() if fight.state != Fight.DOWN else 0.0; rig.yaw_rate = 0.0; rig.grounded = true; rig.vertical_speed = 0.0; rig.stalk = 0.0; rig.exertion = 1.0 - stamina; rig.update_rig(dt); return
	var face := fight.square()
	if attack and fight.strike(): attack = false
	if face and cam: fight.hold(dt, _pressed("attack"))
	if hunt.step(dt, attack, _pressed("attack") and _stagger <= 0.0 or auto.get("eat", false), _just("carry") and _stagger <= 0.0):
		if hunt.state != Hunt.HOLD: stamina = clampf(stamina + dt / 40.0, 0.0, 1.0)
		if stamina <= 0.0: winded = true
		velocity = Vector3.ZERO; pose = 0; _air_time = 0.0; _crouch = -1.0
		rig.speed = speed; rig.yaw_rate = yaw_rate; rig.grounded = true; rig.vertical_speed = 0.0; rig.exertion = 1.0 - stamina; rig.update_rig(dt)
		if is_nan(global_position.x): global_position = _safe
		return
	if amount > 0.1 or attack: _hush()
	var heft := -1.0
	if hunt.state == Hunt.CARRY:                                # a mouthful: no leaping, swiping or stalking
		heft = hunt.heft(); stalking = false; attack = false; pose = 0; _just("jump"); _lunge = false
		if _just("roar"): hunt.put_down(); heft = -1.0; _roar_now(false)      # he needs his mouth for that
	var getting_up := maxf(rig.sit, rig.lie) > 0.12
	# ---- how fast does the lion want to go
	var sprint := _pressed("sprint") and not winded and not stalking and amount > 0.5
	var goal := (STALK if stalking else TROT if jogging or winded and _pressed("sprint") else WALK) * amount
	flat_out = sprint and _in_earnest(dt)
	if sprint: goal = (GALLOP if flat_out else LOPE * (1.0 if cam else 1.15)) * Genes.speed(rig.genes, male or cub) * vigour * lerpf(0.86, 1.0, smoothstep(0.0, 0.2, hunt.food))      # a starving lion is slower
	if rig.shaking():                                            # he stands to shake himself, unless there is something better to do
		if sprint or attack or hunt.state != Hunt.NONE or not is_on_floor(): rig.stop_shake()
		else: goal = 0.0
	goal *= pace * (1.0 - 0.42 * smoothstep(0.12, 0.62, Ripples.depth(position) / size))      # water holds the legs back
	if heft >= 0.0: goal = lerpf(4.4, 2.1, heft) if sprint else lerpf(1.6, 1.15, heft) * amount if not jogging else lerpf(3.2, 1.5, heft) * amount
	if heft > 0.4 and winded: goal = 0.0      # too heavy to go on: he stands and pants until he has some strength back
	if getting_up or rig.is_roaring() and speed < 2.5 or pose > 0: goal = 0.0
	if face and hunt.state != Hunt.NONE or springing: face = null
	if face: goal = minf(goal * (1.0 if cam == null else 1.35), 3.4 * pace)
	var want_yaw := heading
	if amount > 0.1:
		var cy := cam.yaw if cam and not auto.has("yaw") else float(auto.get("yaw", 0.0))
		if lock and not auto.has("yaw"):                          # forward means "at the animal", cutting the corner when it runs
			var here := Vector2(position.x, position.z); var to := lock.p2() + lock.fwd() * lock.speed * clampf(here.distance_to(lock.p2()) / 15.0, 0.0, 1.2) - here
			var w := to.normalized()
			if here.distance_to(lock.p2()) > 3.0: w += lock.herd.world.avoid(here, w, speed) * (0.8 if speed > 3.0 else 1.4)
			_round -= dt
			if _stuck > 0.45:
				_stuck = 0.0; _way = -_way if _round > -1.5 else (1.0 if randf() < 0.5 else -1.0); _round = 2.2
			if _round > 0.0: w = w.rotated(_way * 1.75)
			cy = atan2(-w.x, -w.y)
		want_yaw = cy + atan2(-stick.x, -stick.y)
	var walk := want_yaw                                         # where he goes; his face may be turned to another lion
	if face: var fv := face.position - position; want_yaw = atan2(-fv.x, -fv.z)
	var diff := angle_difference(heading, want_yaw)
	if not face: goal *= clampf(remap(absf(diff), 0.5, 2.2, 1.0, 0.22), 0.22, 1.0)
	var grounded := is_on_floor()
	if grounded:
		var accel := 5.2 if goal > 4.5 else 2.6
		if goal < speed: accel = 8.5 if speed > 5.0 else 3.4
		speed = move_toward(speed, goal, accel * dt)
	# ---- a running lion cannot pivot: grip limits the turning circle
	var max_turn := minf(lerpf(1.9, 1.5, clampf(speed / 4.0, 0, 1)), 9.5 / maxf(speed, 0.1)) * (0.25 if not grounded else 1.0)
	if heft >= 0.0: max_turn *= lerpf(0.85, 0.5, heft)
	if face: max_turn = 3.4
	if getting_up: max_turn = 0.0
	var turn_goal := clampf(diff * (3.2 if not face else 5.0), -max_turn, max_turn) if amount > 0.1 or face else 0.0
	yaw_rate = lerpf(yaw_rate, turn_goal, 1.0 - exp(-7.0 * dt))
	heading = wrapf(heading + yaw_rate * dt, -PI, PI); rotation.y = heading
	stamina = clampf(stamina + (dt * (lerpf(0.05, -0.045, heft) - (lerpf(0.05, 0.075, heft) if sprint else 0.0)) if heft >= 0.0 and speed > 0.3 else -dt / ((16.0 if flat_out else 90.0 if cam else 400.0) * vigour * Genes.wind(rig.genes)) if sprint and speed > 5.0 else dt / (15.0 if heft >= 0.0 or pose == 2 else 18.0 if speed < 0.5 else 24.0 if speed < 2.5 else 36.0)), 0.0, 1.0)
	if stamina <= 0.0: winded = true
	elif stamina > 0.25: winded = false
	# ---- leap: gather, then spring
	if _just("jump") and grounded and _crouch < 0.0 and not getting_up: _crouch = 0.0; rig.land(2.2)
	if _crouch >= 0.0:
		_crouch += dt
		if _crouch > lerpf(0.20, 0.07, clampf(speed / 8.0, 0, 1)):
			_crouch = -1.0; speed = maxf(speed, 3.2 if amount > 0.1 else 2.0); velocity.y = lerpf(5.6, 6.4, clampf(speed / GALLOP, 0, 1)); grounded = false; floor_snap_length = 0.0; _air_time = 0.05; springing = true
			var o: Lion = fight.leap_at() if heft < 0.0 else null; var m: Prey = hunt.mark() if heft < 0.0 and o == null else null
			if o: fight.prize = o; var far := fight.at(o).distance_to(Vector2(position.x, position.z)); velocity.y = 4.0; speed = clampf((far - 0.7) / 0.46, 4.0, 14.0); growl("snarl", 2.0)
			if m:                                                     # flat and long, to come down on its back
				quarry = m; leapt = speed > 5.0; var gap := m.p2().distance_to(Vector2(position.x, position.z)); velocity.y = 4.7; speed = clampf(m.speed + (gap - 1.0) / 0.5, speed, minf(speed + 5.0, 18.0)); stamina = maxf(stamina - 0.05, 0.0); growl("snarl")
	if _lunge and is_instance_valid(quarry):
		_lunge = false
		if grounded: speed = clampf(maxf(speed + 2.0, quarry.speed + 6.5), 7.0, 19.0); velocity.y = 3.3; leapt = false; grounded = false; floor_snap_length = 0.0; _air_time = 0.05; springing = true; growl("snarl")
	if springing and is_instance_valid(quarry):                   # adjust in the air, like a cat
		var q := quarry.p2() + quarry.fwd() * quarry.speed * 0.18 - Vector2(position.x, position.z); heading = lerp_angle(heading, atan2(-q.x, -q.y), 1.0 - exp(-14.0 * dt)); rotation.y = heading
	if springing and is_instance_valid(fight.prize):
		var q := fight.at(fight.prize) - Vector2(position.x, position.z); heading = lerp_angle(heading, atan2(-q.x, -q.y), 1.0 - exp(-14.0 * dt)); rotation.y = heading; if q.length() < 1.6 * size: fight.lands()
	elif is_on_floor() and _air_time <= 0.0: fight.prize = null
	var fwd := -global_transform.basis.z
	if face and grounded and speed > 0.05: _course = lerp_angle(_course, walk if amount > 0.1 else _course, 1.0 - exp(-9.0 * dt)); fwd = Vector3(-sin(_course), 0, -cos(_course))      # sideways and backwards, always facing him
	else: _course = heading
	velocity.x = fwd.x * speed + _shove.x; velocity.z = fwd.z * speed + _shove.z; _shove = _shove.lerp(Vector3.ZERO, 1.0 - exp(-(3.5 if grounded else 0.8) * dt))
	if grounded: velocity.y = minf(velocity.y, 0.0) - 1.0 * dt
	else: velocity.y -= GRAVITY * dt; _fall = velocity.y
	move_and_slide(); hunt.push_out()
	if is_on_floor():
		if _air_time > 0.12: rig.land(clampf(-_fall * 0.42, 0.6, 3.6)); _play_step(1.0)
		_air_time = 0.0; floor_snap_length = 0.45; springing = springing and velocity.y > 0.5
		if not springing: quarry = null; leapt = false
	else: _air_time += dt
	var hv := Vector2(velocity.x, velocity.z).length()
	_stuck = _stuck + dt if lock and amount > 0.3 and goal > 0.5 and is_on_wall() and hv < 0.45 * goal and is_on_floor() and absf(diff) < 0.7 else 0.0
	if is_on_floor() and hv < speed - 0.4: speed = maxf(hv, 0.0)      # ran into something
	_unwedge(dt, amount > 0.4 and goal > 0.2)
	if _just("roar"): _roar_now(speed < 0.3 and amount < 0.1)
	if attack and not springing and rig.swipe(): growl("snarl", -4.0); swiped.emit(); if cam: _cuff()
	# ---- hand over to the animator
	rig.speed = speed; rig.yaw_rate = yaw_rate; rig.grounded = is_on_floor() or _air_time < 0.09 and velocity.y <= 0.5
	rig.vertical_speed = velocity.y
	rig.stalk = move_toward(rig.stalk, 1.0 if stalking and pose == 0 else 0.0, dt * 2.4)
	rig.exertion = 1.0 - stamina
	if is_instance_valid(cuddle): _nuzzle(dt)
	else: rig.calm = move_toward(rig.calm, 0.0, dt); rig.bow = move_toward(rig.bow, 0.0, dt); rig.tilt = move_toward(rig.tilt, 0.0, dt)
	if is_instance_valid(cuddle): pass
	elif greet != Vector3.ZERO:
		heading = lerp_angle(heading, atan2(-greet.x, -greet.z), 1.0 - exp(-2.5 * dt)); rotation.y = heading; rig.look_dir = (greet + Vector3(0, -0.15 + 0.22 * sin(Time.get_ticks_msec() * 0.0021), 0) + global_basis.x * 0.30 * sin(Time.get_ticks_msec() * 0.0016)).normalized()
	elif auto.has("look"): rig.look_dir = auto.look
	elif face and not rig.is_roaring(): rig.look_dir = (face.rig.head_position() - rig.head_position()).normalized()
	elif lock and not rig.is_roaring(): rig.look_dir = (lock.position + Vector3.UP * 0.9 - rig.head_position()).normalized()
	elif cam: rig.look_dir = cam.aim() if not rig.is_roaring() else (fwd + Vector3.UP * 0.12).normalized()
	rig.update_rig(dt)
	if hunt.state == Hunt.CARRY: hunt.tow(dt)

var _rub := randf() * 9.0
## Cheek against cheek, slowly up and down, first on one side and then on the other. Lying down he only leans his head over and shuts his eyes.
func _nuzzle(dt: float) -> void:
	_rub += dt; var o := cuddle; var down := pose == 2; var small := o.size < size * 0.8; var side := 1.0 if fmod(_rub, 7.0) < 3.5 else -1.0; if down: side = signf(global_basis.x.dot(o.position - position))
	var v := o.position - position; if not down: heading = lerp_angle(heading, atan2(-v.x, -v.z) + (0.0 if small else 0.13 * side), 1.0 - exp(-2.6 * dt)); rotation.y = heading
	var neck := position + Vector3.UP * (0.62 if down else 0.92) * size - global_basis.z * 0.3 * size; var to := o.rig.head_position() + o.global_basis.x * 0.10 * side * o.size + Vector3.UP * (0.10 * sin(_rub * 2.1) + (0.0 if small else 0.02)) - neck
	var aim := to.normalized(); if down and to.length() < 0.5 * size: aim = (-global_basis.z + global_basis.x * side * 0.7 + Vector3.DOWN * 0.25).normalized()
	rig.look_dir = aim; rig.calm = move_toward(rig.calm, 1.0, dt * 0.6); rig.bow = move_toward(rig.bow, clampf((neck.y - o.rig.head_position().y) / (0.75 * size), 0.0, 1.0) * (0.5 if down else 1.0), dt * 0.9); rig.tilt = lerpf(rig.tilt, side * (0.34 + 0.12 * sin(_rub * 2.1 + 1.0)), 1.0 - exp(-3.0 * dt))

## Between rock and hillside a lion can slide into a place too steep to walk out of. After a moment of trying he claws his way up instead.
func _unwedge(dt: float, trying: bool) -> void:
	if _climb > 0.0:
		_climb -= dt; if _climb <= 0.0: floor_max_angle = deg_to_rad(48)
	if not trying or position.distance_to(_wedge_at) > 0.45: _wedge = 0.0; _wedge_at = position; return
	_wedge += dt; if _wedge < 1.1: return
	var a := Vector2.ZERO; var pinched := not is_on_floor() or test_move(global_transform, Vector3.UP * 0.25)
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal(); var q := Vector2(n.x, n.z); if q.length() < 0.35: continue
		if a != Vector2.ZERO and a.dot(q.normalized()) < 0.25: pinched = true
		a = q.normalized()
	_wedge = 0.6; if not pinched: return
	if position.distance_to(_tries_at) > 1.3: _tries = 0; _tries_at = position
	_tries += 1
	if _tries > 3:                                             # nothing helps: the nearest open ground
		var w: Savanna = hunt.herds()[0].world; _tries = 0
		for k in 90:
			var q := Vector2(position.x, position.z) + Vector2.from_angle(k * 2.4) * (2.0 + k * 0.12)
			if w.is_free(q, 0.9) and absf(w.ground(q.x, q.y) - w.ground(q.x + 0.8, q.y)) < 0.5 and absf(w.ground(q.x, q.y) - w.ground(q.x, q.y + 0.8)) < 0.5: global_position = Vector3(q.x, w.ground(q.x, q.y) + 0.2, q.y); velocity = Vector3.ZERO; speed = 0.0; reset_physics_interpolation(); return
	_climb = 1.6; floor_max_angle = deg_to_rad(74); velocity.y = 4.4; floor_snap_length = 0.0; speed = maxf(speed, 1.8)

## One breath with each heave of the chest: louder the more tired he is, nothing to hear when he is fresh.
func _on_breath(out: bool) -> void:
	var tired := clampf((0.68 - stamina) / 0.6, 0.0, 1.0)
	if tired > 0.0 and not rig.is_roaring() and not _voice.playing: _breathe(out, lerpf(-24.0, -5.0, sqrt(tired)))
func _breathe(out: bool, db: float) -> void:
	var p: AudioStreamPlayer3D = _sfx["breath_out" if out else "breath_in"]; p.volume_db = db; p.pitch_scale = voice * clampf(1.55 - 0.55 * size, 0.9, 1.5); p.play()

func _on_paw(leg: int, pos: Vector3, strength: float) -> void:
	if pos.distance_to(global_position) > 3.0: return
	if Ripples.step(pos, strength, size, velocity): return
	_play_step(strength, leg)
	if strength > 0.55: get_tree().call_group("dust", "puff", pos, strength)
static var grass := Callable()          # how much grass stands at a place, 0..1
var _last_step := 0
## Soft pads: a quiet, deep touch, and the grass it brushes. Small lions are lighter; at a stalk there is almost nothing to hear.
func _play_step(s: float, leg := 1) -> void:
	_last_step = (_last_step + randi_range(1, 5)) % 6; s = clampf(s, 0.0, 1.0); var p: AudioStreamPlayer3D = _sfx["step%d" % (_last_step + 1)]; var small := lerpf(-9.0, 0.0, clampf((size - 0.3) / 0.6, 0.0, 1.0)) - 8.0 * rig.stalk
	p.volume_db = lerpf(-24.0, -4.0, s) + small + randf_range(-2.0, 1.0) - (3.0 if leg % 2 == 0 else 0.0); p.pitch_scale = randf_range(0.92, 1.08) * lerpf(1.35, 1.0, clampf((size - 0.3) / 0.6, 0.0, 1.0)); p.play()
	var high: float = grass.call(position.x, position.z) if grass.is_valid() else 0.4
	if high < 0.08: return
	var g: AudioStreamPlayer3D = _sfx["step_grass%d" % randi_range(1, 6)]; g.volume_db = lerpf(-36.0, -15.0, s) + small * 0.6 + lerpf(-12.0, 2.0, high) + randf_range(-3.0, 0.0); g.pitch_scale = randf_range(0.85, 1.12); g.play()
