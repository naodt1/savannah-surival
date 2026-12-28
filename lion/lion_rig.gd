class_name LionRig
extends Node3D
## Procedural big-cat animator. No canned clips: every frame it runs a footfall pattern, pins the stance
## paws to the world, solves the legs with IK and flexes the spine, shoulder blades, neck and tail.
##
## Rig space: -Z forward, +X the lion's right, +Y up. All bone rests are unrotated, so a bone's global
## pose is simply "rotation away from the neutral stance" + joint position.

const LEGS: Array[String] = ["LH", "LF", "RH", "RF"]
# speed            m/s     0.0   0.5   1.3   2.2   4.0   7.0   10.0  14.0
const SPEED: Array[float] = [0.0, 0.5, 1.3, 2.2, 4.0, 7.0, 10.0, 14.0]
const STRIDE: Array[float] = [0.7, 0.85, 1.25, 1.65, 2.3, 3.3, 4.2, 5.2]      # metres per full cycle
const DUTY: Array[float] = [0.74, 0.70, 0.64, 0.56, 0.43, 0.31, 0.25, 0.20]   # part of the cycle a paw is down
# touchdown times within the cycle:             LH   LF    RH    RF
const WALK: Array[float] = [0.0, 0.22, 0.50, 0.72]      # four-beat lateral sequence
const TROT: Array[float] = [0.0, 0.50, 0.50, 1.00]      # diagonal pairs
const GALLOP: Array[float] = [0.0, 0.63, 0.12, 0.52]    # rotary gallop, two airborne moments

# ---- set by the controller every frame
var speed := 0.0
var yaw_rate := 0.0
var grounded := true
var vertical_speed := 0.0
var stalk := 0.0           # 0..1 belly-low stalking
var look_dir := Vector3.FORWARD   # world
var exertion := 0.0        # 0..1, drives panting
var _breath := 0.0         # radians: in while the chest rises, out while it falls
signal breathed(out: bool)
var sit := 0.0
var lie := 0.0
var calm := 0.0           # content: eyes half closed, ears soft
var bow := 0.0            # the neck lowered to somebody small
var tilt := 0.0           # the head laid over to one side, against another
var grab := 0.0            # 0..1 reared up against prey, forepaws at grab_l / grab_r (world)
var grab_l := Vector3.ZERO
var grab_r := Vector3.ZERO
var grab_lift := 1.0       # 0 wildebeest-high .. 1 buffalo-high, 2 and more: up on his hind legs against another lion
var fell := 0.0            # 0..1 thrown over, off his feet
var fell_side := 1.0       # +1 he comes down on his left
var belly := 0.0           # 0 flat on the side .. 1 on his back, paws up
var thrash := 0.0          # 0..1 paws and claws working while he lies there
var limp := 0.0            # 0..1 dead
var menace := 0.0          # 0..1 face to face with a rival: head low, ears back, teeth
var cower := 0.0           # 0..1 giving up: pressed to the ground, tail tucked in
var maul := 0.0            # 0..1 teeth in another lion, shaking the head
var _knock := 0.0; var _knock_v := 0.0      # the head thrown aside by a blow
## A blow on the head from one side: +1 it comes from his right.
func reel(side: float, hard: float) -> void: _knock_v += side * hard
var feed := 0.0            # 0..1 head down on a carcass
var chewing := false
var carry := 0.0           # 0..1 a carcass in the jaws
var carry_side := 1.0      # +1 it hangs on his right
var carry_load := 0.0      # 0 an impala .. 1 a buffalo
var ground_probe: Callable # (Vector3) -> Dictionary {position, normal}

signal paw_landed(leg: int, pos: Vector3, strength: float)

var phase := 0.0
var gait_name := "Standing"
var skel: Skeleton3D
var _id := {}
var _rest: Array[Vector3] = []
var _tail_tip: Array[Vector3] = []
var _parent: Array[int] = []
var _pos: Array[Vector3] = []
var _bas: Array[Basis] = []
var _feet: Array[Dictionary] = []
var _time := 0.0
var _height := Vector2.ZERO       # smoothed ground height under hind / fore quarters (world y)
var _height_ready := false
var _air := 0.0
var _slope := 0.0                 # hill along the body, + nose up
var _cross := 0.0                 # hill across the body, + right side higher
var _sink := 0.0                  # how far he crouches so that every planted paw can reach the ground
var _over := 0.0                  # the longest reach that was too long this frame
var _drop := 0.0                  # landing compression spring
var _drop_v := 0.0
var _curve := 0.0
var _look := Vector2.ZERO
var _tailp: Array[Vector3] = []
var _blink := 2.0
var _roar := -1.0
var _swipe := -1.0
var _jaw := 0.0
var _sway := Vector3.ZERO
var _sway_v := Vector3.ZERO
var _last_vel := Vector3.ZERO
var _last_pos := Vector3.ZERO
var _speed_s := 0.0
var _accel_s := 0.0
var _hair_mats: Array[ShaderMaterial] = []
static var ROARS: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/roars.json"))      # loudness of each recording, 20 samples a second
var _voice: Array = []
var mark := 0.0            # 1 fades to 0: tail up, leaving scent
var snarl := 0.0           # 1 fades to 0: teeth bared
const SWIPE_TIME := 0.74
const SWIPE_HITS := 0.24          # seconds until the paw is where it hurts
## A blow with the paw, the way cats give it: the weight goes over to the other foreleg and the shoulder draws back, then the shoulder
## leads, the chest turns behind it, and the paw hooks inwards and down. Where the paw is: [time, outwards, up, ahead of the shoulder].
const BLOW := [[0.0, 0.0, -0.61, -0.05], [0.08, 0.04, -0.46, 0.08], [0.15, 0.09, -0.36, 0.20], [0.205, 0.10, -0.17, 0.47], [0.25, -0.02, -0.10, 0.68], [0.31, -0.18, -0.24, 0.60], [0.40, -0.17, -0.45, 0.40], [0.52, -0.04, -0.56, 0.14], [0.74, 0.0, -0.61, -0.05]]
var _paw := 1.0                   # which one: 1 right, -1 left
var _draw := 0.0; var _hit := 0.0 # how far he has drawn back, how far he is in the blow
static func _blow(t: float) -> Vector3:
	var i := 0
	while i < BLOW.size() - 2 and t > BLOW[i + 1][0]: i += 1
	var at := func(k: int) -> Vector3: var q: Array = BLOW[clampi(k, 0, BLOW.size() - 1)]; return Vector3(q[1], q[2], -q[3])
	var ti := func(k: int) -> float: return BLOW[clampi(k, 0, BLOW.size() - 1)][0]
	return (at.call(i) as Vector3).cubic_interpolate_in_time(at.call(i + 1), at.call(i - 1), at.call(i + 2), clampf(inverse_lerp(ti.call(i), ti.call(i + 1), t), 0.0, 1.0), ti.call(i + 1) - ti.call(i), ti.call(i - 1) - ti.call(i), ti.call(i + 2) - ti.call(i))
const CHAIN := 0.42                # after this long the other paw may follow
func _weigh_blow(rest_pose: float, v: float) -> void:
	var t := _swipe; _draw = 0.0; _hit = 0.0; if t < 0.0: return
	var k := (1.0 - rest_pose) * (1.0 - 0.7 * _ss(2.0, 5.0, v)) * (1.0 - grab) * (1.0 - fell); _draw = _ss(0.0, 0.14, t) * (1.0 - _ss(0.16, 0.25, t)) * k; _hit = _ss(0.17, 0.27, t) * (1.0 - _ss(0.36, 0.72, t)) * k
## Shaking the water off: a twist that starts at the nose and runs back to the tip of the tail, four times a second.
const SHAKE_TIME := 1.95
var _shake := -1.0; var _rolled := false
func shake() -> void: if _shake < 0.0: _shake = 0.0
func shaking() -> bool: return _shake >= 0.0
func stop_shake() -> void: if _shake >= 0.0: _shake = maxf(_shake, 1.45)
func _brace() -> float: return smoothstep(0.0, 0.25, _shake) * smoothstep(SHAKE_TIME, 1.45, _shake) if _shake >= 0.0 else 0.0
func _twist(late: float) -> float:
	if _shake < 0.0: return 0.0
	var t := _shake - late; return sin(t * TAU * lerpf(4.3, 5.4, clampf((1.0 - size) / 0.7, 0.0, 1.0))) * smoothstep(0.0, 0.22, t) * smoothstep(1.42, 1.02, t) * smoothstep(SHAKE_TIME, SHAKE_TIME - 0.15, _shake)
var size := 1.0            # body size against a grown male; small bodies take shorter, quicker steps
const JAW := Vector3(0, -0.09, -0.21)

func _ready() -> void:
	skel = preload("res://lion/lion_model.scn").instantiate()
	add_child(skel)
	for i in skel.get_bone_count():
		_id[skel.get_bone_name(i)] = i
		_parent.append(skel.get_bone_parent(i))
		_rest.append(skel.get_bone_global_rest(i).origin)
		_tail_tip.append(skel.get_bone_meta(i, "tail"))
		_pos.append(_rest[i]); _bas.append(Basis())
	for n in ["Body", "Fur", "Mane", "Tuft"]:
		var mi := skel.get_node(n) as MeshInstance3D; var mat := mi.mesh.surface_get_material(0).duplicate() as ShaderMaterial      # each lion has its own coat
		mi.set_surface_override_material(0, mat); _hair_mats.append(mat)
	for i in 4:
		var s := LEGS[i][0]; var fore := LEGS[i][1] == "F"
		var f := {side = 1.0 if s == "R" else -1.0, fore = fore, swing = false, t = 0.0, from = Vector3.ZERO, pos = Vector3.ZERO, yaw = 0.0, from_yaw = 0.0, normal = Vector3.UP, dur = 0.3, tilt = 0.0}
		f.bones = [_id[("humerus_" if fore else "femur_") + s], _id[("forearm_" if fore else "tibia_") + s], _id[("hand_" if fore else "foot_") + s], _id[("ftoes_" if fore else "htoes_") + s]]
		f.scap = _id["scapula_" + s] if fore else -1
		f.l1 = _rest[f.bones[0]].distance_to(_rest[f.bones[1]]); f.l2 = _rest[f.bones[1]].distance_to(_rest[f.bones[2]]); f.l3 = _rest[f.bones[2]].distance_to(_rest[f.bones[3]])
		f.home = _rest[f.bones[3]]
		_feet.append(f)
	reset_pose()

func reset_pose() -> void:
	_height_ready = false; _last_pos = global_position
	for f in _feet:
		f.pos = _probe(global_transform * (f.home as Vector3)); f.swing = false; f.yaw = global_rotation.y
	_tailp.clear()
	for i in 8: _tailp.append(global_transform * (_rest[_id.tail1 + i] if i < 7 else _tail_tip[_id.tail7]))
	_taild.clear(); _tailv.clear(); _tail_vel = Vector3.ZERO
	for i in 7: _taild.append((_tailp[i + 1] - _tailp[i]).normalized()); _tailv.append(Vector3.ZERO)

## Puts him in a pose at once, paws and tail settled: 0 standing, 1 sitting, 2 lying.
func settle(p: int) -> void:
	speed = 0.0; yaw_rate = 0.0; grounded = true; stalk = 0.0; reset_pose()
	for i in 80: var k := 0.99 if i < 60 else 1.0; sit = k * float(p == 1); lie = k * float(p == 2); update_rig(1.0 / 30.0)

## A growing mane, darker with the years, and a greying old coat.
var genes := Genes.plain()
var _eye_mat: ShaderMaterial
var _shine: MeshInstance3D; var _open_was := 1.0
## Its own face, legs, spots and eyes.
func _own_looks(a: float) -> void:
	var g := genes; if not g.has("muzzle"): return
	var grown := smoothstep(0.3, 2.5, a)
	for i in 2:
		var m := _hair_mats[i]; m.set_shader_parameter("shape", Vector4(g.muzzle, g.cheeks, g.limbs, g.belly) * lerpf(0.6, 1.0, grown)); m.set_shader_parameter("seed", float(g.seed))
		m.set_shader_parameter("signs", Vector4(lerpf(0.0, 0.75, float(g.spots)), 0.62 * (1.0 - smoothstep(0.2, 1.9, a)), g.lines, clampf(1.0 - float(g.nose) - 0.35 * smoothstep(3.0, 9.0, a) + 0.4 * (1.0 - grown), 0.0, 1.0)))
	if _eye_mat == null: var e := skel.get_node("Eyes") as MeshInstance3D; _eye_mat = e.mesh.surface_get_material(0).duplicate(); e.set_surface_override_material(0, _eye_mat)
	_eye_mat.set_shader_parameter("iris", Genes.iris(g))
func show_scars(list: Array) -> void: for i in 2: Scars.paint(_hair_mats[i], list)
func set_age(a: float, is_male: bool) -> void:
	var on := is_male and a > 1.1; skel.get_node("Mane").visible = on; var g := smoothstep(0.9, 4.9, a) * lerpf(1.0, 0.82, smoothstep(10.0, 14.0, a)); var old := smoothstep(9.5, 14.0, a); var coat := Genes.tint(genes); var pale := Genes.pale(genes); var fur: float = genes.fur; var white := Genes.kind(genes) == Genes.WHITE
	for i in 2:
		var m := _hair_mats[i]; m.set_shader_parameter("mane", smoothstep(1.0, 3.0, a) if is_male else 0.0); m.set_shader_parameter("tint", coat * Color(1, 1, 1).lerp(Color(1.10, 1.04, 0.96), 1.0 - smoothstep(0.0, 1.5, a)).lerp(Color(0.70, 0.73, 0.78), old))
		m.set_shader_parameter("bib", 0.92); m.set_shader_parameter("pale", pale); m.set_shader_parameter("marks", float(genes.marks) * (0.25 if white else 0.6)); m.set_shader_parameter("bulk", float(genes.build) * smoothstep(0.8, 3.2, a) * (1.0 if is_male else 0.8) - 0.35 * smoothstep(11.0, 15.0, a))
	_hair_mats[2].set_shader_parameter("bulk", _hair_mats[0].get_shader_parameter("bulk"))
	_hair_mats[1].set_shader_parameter("fur_length", 0.021 * (0.55 + 0.9 * fur + 0.35 * (1.0 - smoothstep(0.0, 1.0, a))))
	# a young male's mane is short, light and close to the neck; it lengthens, darkens and spreads until he is about six
	var c := Genes.mane_colours(genes); var late := smoothstep(1.6, 5.0, a); var far := float(genes.get("reach", 0.5)) * smoothstep(2.0, 5.5, a) * lerpf(1.0, 0.7, old)
	if not white: c[2] = c[1].lerp(c[2], late); c[1] = c[0].lerp(c[1], lerpf(0.5, 1.0, late))
	for i in 3: c[i] = c[i].lerp(Color(c[i].get_luminance(), c[i].get_luminance(), c[i].get_luminance()).lerp(Color("8d8780"), 0.3), 0.4 * old)
	for i in 4:
		var m := _hair_mats[i]; var tuft := i == 3; var dark_tuft := Color("231a17") if not white else Color("bda983")
		m.set_shader_parameter("mane_in", (Color("a98d68") * coat.lerp(Color.WHITE, 0.6) if not white else Color("cbb794")) if tuft else c[0]); m.set_shader_parameter("mane_mid", dark_tuft.lerp(Color("5b4736"), 0.55) if tuft else c[1]); m.set_shader_parameter("mane_out", dark_tuft if tuft else c[2])
		m.set_shader_parameter("mane_split", 0.44); m.set_shader_parameter("reach", 1.0 if tuft else far)
	_hair_mats[3].set_shader_parameter("grow", lerpf(0.30, 1.0 if is_male else 0.86, smoothstep(0.15, 2.6, a)))      # cubs have hardly a tuft
	_hair_mats[2].set_shader_parameter("grow", lerpf(0.22, lerpf(0.66, 1.18, fur), g)); _young = 1.0 - smoothstep(0.0, 2.4, a); _own_looks(a)
var _young := 0.0
func set_mane(on: bool) -> void:
	skel.get_node("Mane").visible = on
	for i in 2: _hair_mats[i].set_shader_parameter("mane", 1.0 if on else 0.0)

var _rate := 1.0          # a higher voice is also a quicker one
func roar(which: String, rate := 1.0) -> bool:
	if _roar >= 0.0: return false
	_voice = ROARS[which].env; _roar = 0.0; _rate = rate; return true
func stop_roar() -> void: _roar = -1.0
func swipe() -> bool:
	if _swipe >= 0.0 and _swipe < CHAIN or not grounded or speed > 6.0 or fell > 0.05: return false
	_swipe = 0.0; _paw = -_paw      # one and then the other; on the move, the one that is in the air anyway
	if speed > 0.4: for f in _feet: if f.fore and f.swing and f.get("blow", -1.0) < 0.0: _paw = f.side
	for f in _feet: if f.fore and f.side == _paw: f.blow = 0.0
	return true
func is_roaring() -> bool: return _roar >= 0.0
func roar_level() -> float: return _roar_env() if _roar >= 0.0 else 0.0
func head_position() -> Vector3: return global_transform * _pos[_id.head]
## Where the teeth meet, in the world.
func point(bone: String) -> Vector3: return global_transform * _pos[_id[bone]]
func foot(i: int) -> Vector3: return _feet[i].pos
## Wet up to this height (as he was made, 1 m tall), and how wet.
func soaked(h: float, a: float) -> void: for m in _hair_mats: m.set_shader_parameter("soak", Vector2(h, a))
## Blood round the mouth: comes with eating, wears off in some minutes, sooner in water and rain.
var gore := 0.0; var _gore := -1.0; var _pull := 0.0; var _scrap: MeshInstance3D; static var _scrap_mesh: ArrayMesh
func _messy(dt: float) -> void:
	if feed > 0.5 and chewing: gore = minf(gore + dt * 0.11, 1.0)
	elif feed > 0.5 or grab > 0.5: gore = maxf(gore, minf(gore + dt * 0.05, 0.30))
	else: gore = maxf(gore - dt * (0.0035 + 0.02 * Weather.rain), 0.0)
	if absf(gore - _gore) > 0.012 or gore == 0.0 and _gore > 0.0:
		_gore = gore; for i in 2: _hair_mats[i].set_shader_parameter("gore", gore); _hair_mats[i].set_shader_parameter("gore_at", _rest[_id.head] + JAW + Vector3(0, -0.035, -0.045))
	# bite, pull a piece off, chew it
	var c := fposmod(_time * 0.34, 1.0); var on := feed * float(chewing); _pull = on * smoothstep(0.30, 0.46, c) * (1.0 - smoothstep(0.62, 0.86, c)); var hold := on > 0.6 and c > 0.33 and c < 0.90
	if hold and _scrap == null:
		if _scrap_mesh == null: _scrap_mesh = _strip()
		_scrap = MeshInstance3D.new(); _scrap.mesh = _scrap_mesh; add_child(_scrap)
	if _scrap:
		_scrap.visible = hold
		if hold: var h := _bas[_id.head]; var s := smoothstep(0.90, 0.66, c); _scrap.transform = Transform3D(Basis(h.x, Vector3.UP.slerp(h.y, 0.5).normalized(), h.z).orthonormalized().scaled(Vector3(1.0, 0.25 + 0.75 * s, 1.0)), _pos[_id.head] + h * (JAW + Vector3(0.015, 0.005, -0.015)))
## A strip of raw meat hanging from the teeth.
static func _strip() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4; var rows := []
	for i in 8:
		var t := i / 7.0; var w := lerpf(0.045, 0.020, t) * r.randf_range(0.8, 1.25) * (0.35 if i == 7 else 1.0); var c := Vector3(sin(t * 5.0) * 0.010, 0.012 - t * 0.155, cos(t * 4.0) * 0.010); var row := []
		for s in 8: var a := TAU * s / 8.0; row.append(c + Vector3(cos(a) * w, 0, sin(a) * w * 0.45))
		rows.append(row)
	for i in 7:
		for s in 8: for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]: st.set_smooth_group(0); st.add_vertex(rows[i + q.x][(s + q.y) % 8])
	st.index(); st.generate_normals(); var m := st.commit(); var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.42, 0.045, 0.035); mat.roughness = 0.3; mat.cull_mode = BaseMaterial3D.CULL_DISABLED; m.surface_set_material(0, mat); return m
func jaw_position() -> Vector3: return global_transform * (_pos[_id.head] + _bas[_id.head] * JAW)
func land(strength: float) -> void: _drop_v -= strength

static func _tab(table: Array[float], v: float) -> float:
	for i in range(1, SPEED.size()):
		if v <= SPEED[i]: return lerpf(table[i - 1], table[i], (v - SPEED[i - 1]) / (SPEED[i] - SPEED[i - 1]))
	return table[-1]
static func _ss(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
static func _damp(a: float, b: float, k: float, dt: float) -> float: return lerpf(b, a, exp(-k * dt))

func _probe(p: Vector3) -> Vector3:
	var r: Dictionary = ground_probe.call(p) if ground_probe.is_valid() else {position = Vector3(p.x, 0, p.z), normal = Vector3.UP}
	return r.position
func _roar_env() -> float:
	if _roar < 0.0: return 0.0
	var i := int(_roar * 20.0); return lerpf(_voice[mini(i, _voice.size() - 1)], _voice[mini(i + 1, _voice.size() - 1)], fmod(_roar * 20.0, 1.0))

func update_rig(dt: float) -> void:
	_time += dt
	var g := global_transform
	var vel := (g.origin - _last_pos) / maxf(dt, 1e-4) if _last_pos.distance_to(g.origin) < 3.0 else Vector3.ZERO
	_last_pos = g.origin
	_speed_s = _damp(_speed_s, speed, 12.0, dt)
	_accel_s = _damp(_accel_s, clampf((speed - _speed_s) * 1.2, -1.5, 1.5), 6.0, dt)
	var real := maxf(_speed_s, absf(yaw_rate) * 0.42 * size); var v := real / sqrt(size)
	var rest_pose := maxf(sit, lie)
	var moving := v > 0.12 and rest_pose < 0.05 and fell < 0.05
	var walk_w := 1.0 - _ss(2.2, 3.2, v)
	var gal := _ss(5.2, 7.4, v)
	var trot_w := (1.0 - walk_w) * (1.0 - gal)
	var move_w := _ss(0.05, 0.6, v) * (1.0 - rest_pose)
	gait_name = "Thrown over" if fell > 0.5 else "Hanging on" if grab > 0.5 else ("Dragging" if carry_load > 0.5 else "Carrying") if carry > 0.5 else "Feeding" if feed > 0.5 and chewing else "Throat hold" if feed > 0.5 else "Airborne" if not grounded else ("Lying" if lie > 0.5 else "Sitting" if sit > 0.5 else "Standing" if not moving else "Stalking" if stalk > 0.5 else "Walk" if walk_w > 0.5 else "Trot" if gal < 0.5 else "Gallop")
	_air = move_toward(_air, 0.0 if grounded else 1.0, dt * (9.0 if grounded else 6.0))
	var stride := size * _tab(STRIDE, v) * lerpf(1.0, 0.86, stalk) * (1.0 - (0.34 if _slope < 0.0 else 0.26) * _ss(0.10, 0.45, absf(_slope)) * (1.0 - 0.4 * gal)); var duty := _tab(DUTY, v)
	if stalk > 0.0: duty = lerpf(duty, 0.74, stalk)
	var freq := real / stride if moving else 0.0
	if grounded: phase = fposmod(phase + freq * dt, 1.0)

	# ------------------------------------------------ paws: when and where
	_update_feet(dt, g, vel, moving, freq, duty, walk_w, gal, rest_pose)

	# ------------------------------------------------ trunk
	_drop_v += (-_drop * 170.0 - _drop_v * 17.0) * dt; _drop = clampf(_drop + _drop_v * dt, -0.24, 0.10)
	var hy := _probe(g * Vector3(0, 0.4, 0.42)).y; var fy := _probe(g * Vector3(0, 0.4, -0.55)).y
	if not _height_ready: _height = Vector2(hy, fy); _height_ready = true
	if grounded:
		_height += Vector2.ONE * -(vel.dot(g.basis.z.normalized())) * tan(clampf(_slope, -0.7, 0.7)) * dt      # he rises and drops with the hill, not after it
		_height.x = _damp(_height.x, clampf(hy, g.origin.y - 0.7, g.origin.y + 0.7), 14.0, dt); _height.y = _damp(_height.y, clampf(fy, g.origin.y - 0.7, g.origin.y + 0.7), 14.0, dt)
	else:
		_height.x = _damp(_height.x, g.origin.y, 22.0, dt); _height.y = _damp(_height.y, g.origin.y, 22.0, dt)
	var ph := phase * TAU
	var was := cos(_breath) > 0.0; _breath = fmod(_breath + dt * lerpf(1.5, 9.5, exertion), TAU); var rises := cos(_breath) > 0.0
	if was != rises: breathed.emit(was)
	var breathe := sin(_breath) * lerpf(0.004, 0.007, exertion)
	var env := _roar_env()
	_curve = _damp(_curve, clampf(yaw_rate * lerpf(0.34, 0.20, gal), -0.5, 0.5), 6.0, dt)

	var slope := atan2(_height.y - _height.x, 0.97 * size); _slope = slope
	var side_r := _probe(g * Vector3(0.32, 0.4, 0)).y; var side_l := _probe(g * Vector3(-0.32, 0.4, 0)).y
	_cross = _damp(_cross, atan2(clampf(side_r - side_l, -0.6 * size, 0.6 * size), 0.64 * size) * float(grounded), 9.0, dt)
	_sink = _damp(_sink, clampf(_sink + _over, 0.0, 0.15) * (1.0 - rest_pose) * (1.0 - _air), 16.0 if _over > 0.0 else 3.0, dt); _over = -0.15
	var flex := cos(ph - TAU * 0.92) * gal * move_w * _ss(5.0, 12.0, v) * (1.0 - _air)      # + gathered, - stretched
	var pitch := slope + cos(ph - TAU * 0.36) * 0.075 * gal * move_w - _accel_s * 0.05 + sin(2.0 * ph) * 0.012 * trot_w
	pitch += _air * clampf(vertical_speed * 0.085, -0.38, 0.42)
	var bob := (cos(2.0 * ph - 1.4) * 0.012 * walk_w + cos(2.0 * ph - TAU * 0.45) * 0.022 * trot_w + cos(2.0 * ph - TAU * 0.86) * 0.026 * gal) * move_w * (1.0 - _air)
	var low := lerpf(0.0, -0.045, _ss(3.0, 12.0, v)) + 0.02 * (1.0 - move_w) * (1.0 - rest_pose) - 0.155 * stalk + _drop + breathe - _sink + 0.10 * maxf(-sin(slope), 0.0) * move_w
	var sway := (sin(ph + 0.5) * 0.014 * walk_w + sin(ph) * 0.004) * move_w
	var base := ((_height.x + _height.y) * 0.5 - g.origin.y) / size
	var mid := Vector3(sway, base + low + bob, 0)
	mid.y -= 0.465 * lie + 0.255 * sit + (0.035 * menace + 0.31 * cower) * (1.0 - grab) * (1.0 - fell)
	pitch += sit * 0.52 + grab * lerpf(0.46, 0.72, grab_lift) - feed * 0.20; mid.y += grab * (lerpf(0.12, 0.27, minf(grab_lift, 1.0)) + 0.055 * maxf(grab_lift - 1.0, 0.0)) - feed * 0.10; mid.z += grab * 0.13 * maxf(grab_lift - 1.0, 0.0) - feed * 0.04
	mid.y -= carry * lerpf(0.015, 0.075, carry_load) - carry * carry_load * sin(2.0 * ph) * 0.014 * move_w; pitch -= carry * carry_load * 0.05
	var hip_yaw := -cos(ph) * (0.075 * walk_w + 0.05 * trot_w) * move_w; var sho_yaw := -cos(ph - TAU * 0.24) * 0.055 * walk_w * move_w
	var hip_roll := -cos(ph - TAU * 0.30) * 0.045 * walk_w * move_w; var sho_roll := -cos(ph - TAU * 0.52) * 0.035 * walk_w * move_w
	var lean := clampf(-yaw_rate * _speed_s * 0.022, -0.24, 0.24) * -1.0
	hip_roll += lean + _cross * 0.62; sho_roll += lean * 1.1 + _cross * 0.62
	if _shake >= 0.0:
		_shake += dt; if _shake > SHAKE_TIME: _shake = -1.0
		sho_roll += 0.36 * _twist(0.10); hip_roll += 0.34 * _twist(0.24); sho_yaw += 0.05 * _twist(0.16); mid.x += 0.022 * _twist(0.17); mid.y -= 0.035 * _brace()
	var pel_p := pitch + flex * 0.30 + sit * 0.20 + lie * 0.04; var ch_p := pitch - flex * 0.24 - sit * 0.10
	_weigh_blow(rest_pose, v)
	if _draw + _hit > 0.0:
		mid += Vector3(_paw * (-0.050 * _draw - 0.030 * _hit), 0.012 * _draw - 0.030 * _hit, 0.050 * _draw - 0.075 * _hit); pel_p += 0.05 * _draw - 0.02 * _hit; ch_p += 0.10 * _draw - 0.09 * _hit
		sho_yaw += _paw * (-0.17 * _draw + 0.27 * _hit); sho_roll += _paw * (0.13 * _draw - 0.15 * _hit); hip_yaw += _paw * (-0.04 * _draw + 0.09 * _hit); hip_roll += _paw * (0.04 * _draw - 0.05 * _hit)
	if fell > 0.0:                                                  # over he goes: the trunk rolls round its own length, the hind end a little later
		var e := _ss(0.0, 1.0, fell); var on_back := lerpf(1.38, 2.62, _ss(0.0, 1.0, belly)); var squirm := thrash * sin(_time * 6.3) * 0.13
		pitch = lerpf(pitch, slope, e); pel_p = lerpf(pel_p, slope + 0.16 * belly * (1.0 - limp), e); ch_p = lerpf(ch_p, slope - 0.10 * belly * (1.0 - limp), e)
		sho_roll = lerpf(sho_roll, fell_side * (on_back + squirm), e); hip_roll = lerpf(hip_roll, fell_side * (on_back - 0.22 + 0.6 * squirm), e * e); sho_yaw += thrash * e * 0.10 * sin(_time * 4.1); hip_yaw -= thrash * e * 0.12 * sin(_time * 4.1)
		mid.y = lerpf(mid.y, base + lerpf(0.215, 0.165, belly) - 0.03 * limp - _rest[_id.spine2].y + breathe * 2.0 * (1.0 - limp), e) + 0.10 * sin(PI * e) * (1.0 - e)
	var b_pel := _euler(pel_p, hip_yaw - _curve * 0.55, hip_roll)
	var b_s1 := _euler(pitch + flex * 0.26, lerpf(hip_yaw, sho_yaw, 0.35) - _curve * 0.25, lerpf(hip_roll, sho_roll, 0.3))
	var b_s2 := _euler(pitch - flex * 0.02, lerpf(hip_yaw, sho_yaw, 0.65) + _curve * 0.12, lerpf(hip_roll, sho_roll, 0.7))
	var b_ch := _euler(ch_p, sho_yaw + _curve * 0.50, sho_roll)
	# anchor the chain at the middle of the back, then grow it both ways
	var m0: Vector3 = _rest[_id.spine2]; var mp := m0 + mid
	_put(_id.root, Basis(), Vector3.ZERO)
	_put(_id.spine2, b_s2, mp)
	var pel := mp - b_s1 * (m0 - _rest[_id.spine1])
	_put(_id.spine1, b_s1, pel); _put(_id.pelvis, b_pel, pel)
	_child(_id.chest, _id.spine2, b_ch)

	_update_head(dt, g, ph, v, walk_w, trot_w, gal, move_w, rest_pose, pitch, flex, env)
	for f in _feet: _solve_leg(f, dt, v, walk_w, rest_pose)
	_update_tail(dt, g, v, gal, move_w)
	_update_hair(dt, g, vel)
	_apply()

func _euler(p: float, y: float, r: float) -> Basis: return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, p) * Basis(Vector3.BACK, r)
func _put(i: int, b: Basis, p: Vector3) -> void: _bas[i] = b; _pos[i] = p
func _child(i: int, parent: int, b: Basis) -> void: _bas[i] = b; _pos[i] = _pos[parent] + _bas[parent] * (_rest[i] - _rest[parent])

# ==================================================================== paws
func _update_feet(dt: float, g: Transform3D, vel: Vector3, moving: bool, freq: float, duty: float, walk_w: float, gal: float, rest_pose: float) -> void:
	var yaw := g.basis.get_euler().y
	var hv := Vector3(vel.x, 0, vel.z)
	if hv.length() > speed + 1.5: hv = hv.normalized() * speed
	var busy := false
	for f in _feet: busy = busy or f.swing
	var worst := -1; var worst_err := 0.085 * size; var go := _ss(0.1, 1.0, speed)
	for i in 4:
		var f := _feet[i]
		var off := lerpf(lerpf(TROT[i], WALK[i], walk_w), GALLOP[i], gal)
		var home: Vector3 = f.home
		home.x *= lerpf(lerpf(1.0, 0.62, _ss(0.6, 2.5, speed)), 0.7, gal)              # tracks narrow with speed
		home.x *= 1.0 + 0.25 * stalk
		if f.fore: home.z += 0.06 * (1.0 - rest_pose)
		var arm: Vector3 = _rest[f.bones[0]] - _rest[_id.spine2]; home.z += (arm.y * sin(_slope) + arm.z * (cos(_slope) - 1.0)) * 0.9 * (1.0 - rest_pose)      # paws stay under hips and shoulders on a hill
		home.z -= (0.46 if f.fore else 0.30) * size * maxf(-sin(_slope), 0.0) * (1.0 - rest_pose) * go * lerpf(1.0, 0.25, _ss(3.0, 8.0, speed / sqrt(size)))      # downhill he reaches ahead and brakes
		home.z -= 0.5 * size * maxf(sin(_slope), 0.0) * (1.0 - rest_pose) * go      # uphill he steps further up, so that the push-off stays within reach
		home.x += -arm.y * sin(_cross * 0.62) * 0.8 * (1.0 - rest_pose)
		if f.fore: home += Vector3(0, 0, -0.05 * sit) + Vector3(f.side * 0.01, 0, -0.42) * lie
		else: home += Vector3(f.side * 0.05, 0, -0.16) * sit + Vector3(f.side * 0.10, 0, -0.17) * lie
		if fell > 0.25: f.pos = _probe(g * home); f.yaw = yaw; f.swing = false; f.t = 0.0; f.air = false; continue
		if not grounded:
			f.swing = true; f.t = 0.5
			var up := clampf(vertical_speed * 0.28, -1.0, 1.0)
			var tuck: Vector3
			if f.fore: tuck = Vector3(0, lerpf(0.10, 0.34, up * 0.5 + 0.5), lerpf(-0.34, -0.22, up * 0.5 + 0.5))
			else: tuck = Vector3(0, lerpf(0.26, 0.10, up * 0.5 + 0.5), lerpf(-0.26, 0.42, up * 0.5 + 0.5))
			var want := g * (home + tuck + Vector3(0, 0, -0.03 * f.side))
			f.pos = want if f.get("air", false) and f.pos.distance_to(want) < 0.02 else (f.pos + hv * dt + Vector3(0, vertical_speed * dt, 0)).lerp(want, 1.0 - exp(-11.0 * dt))
			f.air = true; f.yaw = lerp_angle(f.yaw, yaw, 0.2); f.from = f.pos; f.from_yaw = f.yaw; f.touch = true
			continue
		if f.get("air", false):                                # touch down from a jump
			f.air = false; f.swing = false; f.pos = _probe(f.pos); f.yaw = yaw; paw_landed.emit(i, f.pos, 1.0); f.hold = 0.10
		if moving:
			var p := fposmod(phase - off, 1.0)
			if p < duty:
				if f.swing: _plant(i, f, clampf(0.25 + speed * 0.07, 0.2, 1.0))
				# a stance paw that the body has left behind is released early
				if f.pos.distance_to(g * home) > 0.95 * size: f.swing = true; f.from = f.pos; f.from_yaw = f.yaw; f.t = 0.3
			else:
				if not f.swing: f.swing = true; f.from = f.pos; f.from_yaw = f.yaw
				f.t = (p - duty) / (1.0 - duty)
				var eta := (1.0 - p) / maxf(freq, 0.2); var half := duty / maxf(freq, 0.2) * 0.5
				eta = minf(eta, 0.7); half = minf(half, 0.55)
				var turn := clampf(yaw_rate * (eta + half * 0.8), -0.9, 0.9)
				var land := g.origin + hv.rotated(Vector3.UP, turn * 0.5) * (eta + half) + (g.basis * home).rotated(Vector3.UP, turn)
				_swing(f, _probe(land), yaw + turn, size * lerpf(lerpf(0.10, 0.075, walk_w), 0.17, gal) * (1.0 if f.fore else 0.8) * lerpf(1.0, 0.75, stalk))
		else:
			var target := _probe(g * home)
			if f.swing:
				f.t += dt / 0.34
				if f.t >= 1.0: f.pos = target; _plant(i, f, 0.15)
				else: _swing(f, target, yaw, (0.06 * (1.0 - rest_pose) + 0.015) * size)
			else:
				if rest_pose > 0.01 and rest_pose < 0.999: f.pos = f.pos.lerp(target, 1.0 - exp(-7.0 * dt)); f.yaw = lerp_angle(f.yaw, yaw, 1.0 - exp(-7.0 * dt))
				var e: float = f.pos.distance_to(target) + absf(angle_difference(f.yaw, yaw)) * 0.12
				if e > worst_err: worst_err = e; worst = i
	if worst >= 0 and not busy and grounded and not moving:
		var f := _feet[worst]; f.swing = true; f.t = 0.0; f.from = f.pos; f.from_yaw = f.yaw

func _plant(i: int, f: Dictionary, s: float) -> void:
	f.swing = false; f.t = 0.0
	var r: Dictionary = ground_probe.call(f.pos) if ground_probe.is_valid() else {position = Vector3(f.pos.x, 0, f.pos.z), normal = Vector3.UP}
	f.pos = r.position; f.normal = r.normal; paw_landed.emit(i, f.pos, s)

## How far the ground between two steps rises above the straight line between them.
func _bulge(a: Vector3, b: Vector3) -> float:
	var up := 0.0
	for k: float in [0.25, 0.5, 0.75]: var q := a.lerp(b, k); up = maxf(up, _probe(q).y - q.y)
	return minf(up, 0.4 * size)
func _swing(f: Dictionary, land: Vector3, yaw: float, lift: float) -> void:
	var t: float = f.t
	var e := t * t * (3.0 - 2.0 * t); e = lerpf(e, t, 0.25)
	var p: Vector3 = (f.from as Vector3).lerp(land, e)
	# quick lift, long reach, soft set-down
	# the line from step to step already follows the hill; only what stands above that line needs a higher step
	if t < f.get("seen", 1.0): f.bump = maxf(_bulge(f.from, land) - lift * 0.5, 0.0); f.over = 0.0
	f.seen = t; f.over = lerpf(f.over, f.bump, 0.35)
	p.y += (lift + f.over) * sin(PI * pow(t, 0.8))
	p.y = maxf(p.y, _probe(p).y + lift * 0.45 * sin(PI * t))                  # over the bump, not through it
	f.pos = p; f.yaw = lerp_angle(f.from_yaw, yaw, e); f.normal = (f.normal as Vector3).lerp(Vector3.UP, 0.1).normalized()

# ==================================================================== legs
static func _frame(d: Vector3, side: Vector3) -> Basis:
	var y := d.normalized() if d.length_squared() > 1e-10 else Vector3.UP; var x := side - y * side.dot(y)
	if x.length_squared() < 1e-8: x = y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP)      # pointing exactly along its own side: any level direction will do
	x = x.normalized()
	return Basis(x, y, x.cross(y))
func _aim(i: int, tip: int, to: Vector3, side: Vector3) -> void:
	_bas[i] = _frame(to - _pos[i], side) * _frame(_rest[tip] - _rest[i], Vector3.RIGHT).transposed()

## At the end of a step the heel comes up and the foot rolls onto its toes, just enough for the leg to reach.
static func _roll(meta: Vector3, to_root: Vector3, most: float) -> Vector3:
	if (to_root - meta).length() <= most: return meta
	var l := meta.length(); var a := meta / l; var b := to_root.normalized(); var lo := 0.0; var hi := 1.0
	for i in 6:
		var k := (lo + hi) * 0.5
		if (to_root - a.slerp(b, k) * l).length() > most: lo = k
		else: hi = k
	return a.slerp(b, hi) * l
## A swinging leg folds only so far. Before the knee is pushed up into the body the paw hangs lower, down to the grass, and then the foot trails.
func _hang(ball: Vector3, meta: Vector3, root: Vector3, least: float, room: float) -> Array:
	var d := ball + meta - root; var short := least - d.length(); if short <= 0.0: return [ball, meta]
	var flat := Vector2(d.x, d.z).length(); var want := root.y - sqrt(maxf(least * least - flat * flat, 0.0)); ball.y -= clampf(ball.y + meta.y - want, 0.0, room)
	d = ball + meta - root; if d.length() >= least: return [ball, meta]
	var l := meta.length(); var a := meta / l; var away := Vector3(d.x, maxf(d.y, 0.0), d.z + 0.02).normalized(); var lo := 0.0; var hi := 0.75
	for i in 6:
		var k := (lo + hi) * 0.5
		if (ball + a.slerp(away, k) * l - root).length() < least: lo = k
		else: hi = k
	return [ball, a.slerp(away, hi) * l]
func _solve_leg(f: Dictionary, dt: float, v: float, walk_w: float, rest_pose: float) -> void:
	var gi := global_transform.affine_inverse()
	var b: Array = f.bones
	var ball: Vector3 = gi * (f.pos as Vector3) + Vector3(0, _rest[b[3]].y, 0)
	var fy := Basis(Vector3.UP, f.yaw - global_transform.basis.get_euler().y)
	var root: Vector3
	var swp := 0.0; var bt := -1.0; var down := _ss(0.0, 1.0, fell)
	if f.fore:
		var c: int = _id.chest
		var top := _pos[c] + _bas[c] * (_rest[f.scap] - _rest[c])
		var reach := ball.z - (_pos[c] + _bas[c] * (_rest[b[0]] - _rest[c])).z                    # - ahead, + behind
		# the shoulder blade is slung in muscle: it swings with the leg and rides up when loaded
		var load := 0.0 if f.swing else 1.0
		f.load = _damp(f.get("load", 1.0), load, 14.0, dt)
		top += _bas[c] * Vector3(0, (f.load - 0.55) * (0.030 * walk_w + 0.012) * _ss(0.1, 0.7, v) + stalk * 0.045 + lie * 0.05, 0)
		var sw := clampf(-reach * 0.55 - 0.05, -0.30, 0.36)
		bt = f.get("blow", -1.0)
		if bt >= 0.0:
			var _hit := self._hit if f.side == _paw else 0.0; var _draw := self._draw if f.side == _paw else 0.0
			swp = _ss(0.0, 0.07, bt) * (1.0 - _ss(0.50, SWIPE_TIME, bt)); sw = lerpf(sw, 0.5 * _hit - 0.12 * _draw, swp); top += _bas[c] * Vector3(-0.015 * f.side * _hit, 0.02 * _draw + 0.012 * _hit, 0.02 * _draw - 0.06 * _hit)
			var o := _blow(bt); o.x *= f.side; ball = ball.lerp(_pos[c] + _bas[c] * (_rest[b[0]] - _rest[c]) + o, swp); ball.y = maxf(ball.y, (gi * _probe(f.pos)).y + _rest[b[3]].y)      # never into the ground, not even lying down
			fy = fy * Basis(Vector3.UP, f.side * (0.65 * _hit - 0.15 * _draw) * swp)
		if grab > 0.0: ball = ball.lerp(gi * (grab_r if f.side > 0.0 else grab_l), smoothstep(0.0, 1.0, grab)); sw = lerpf(sw, 0.45, grab)
		f.sw = _damp(f.get("sw", 0.0), sw, 25.0, dt)
		_bas[f.scap] = _bas[c] * Basis(Vector3.RIGHT, f.sw) ; _pos[f.scap] = top
		root = top + _bas[f.scap] * (_rest[b[0]] - _rest[f.scap])
	else:
		root = _pos[_id.pelvis] + _bas[_id.pelvis] * (_rest[b[0]] - _rest[_id.pelvis])
	_pos[b[0]] = root; var own := Vector3.RIGHT; var trunk: Basis = _bas[_id.chest if f.fore else _id.pelvis]
	if down > 0.0:                                                  # off his feet: legs folded over the chest, claws and hind paws raking at whoever stands over him
		var w := _time * (9.0 if f.fore else 7.4) + (1.7 if f.side > 0.0 else 0.0) + (0.0 if f.fore else 2.2); var beat := thrash * (1.0 - limp)
		var off := Vector3(f.side * 0.05, -0.43 + 0.11 * beat * sin(w), -0.20 - 0.16 * beat * cos(w)) if f.fore else Vector3(f.side * 0.09, -0.42 + 0.10 * beat * sin(w), -0.12 - 0.15 * beat * cos(w))
		off = off.lerp(Vector3(f.side * 0.02, -0.63, -0.16) if f.fore else Vector3(f.side * 0.03, -0.62, 0.10), maxf(limp, 0.55 * (1.0 - belly) * (1.0 - thrash)))
		ball = ball.lerp(root + trunk * off, down); ball.y = maxf(ball.y, (gi * _probe(global_transform * ball)).y + 0.045); fy = Basis(fy.get_rotation_quaternion().slerp(trunk.get_rotation_quaternion(), down)); own = fy.x
	# ---- pastern angle: + tips the wrist / hock forward over the paw
	var back := ball.z - root.z
	var want: float
	if f.swing:
		var t: float = f.t
		if f.fore: want = lerpf(0.75, 1.55, _ss(0.0, 0.3, t)) * (1.0 - _ss(0.45, 0.95, t)) - 0.12 * _ss(0.8, 1.0, t)
		else: want = lerpf(0.85, 1.15, _ss(0.0, 0.3, t)) * (1.0 - _ss(0.45, 1.0, t))
		want *= lerpf(0.7, 1.0, _ss(0.5, 2.0, v))
		if _air > 0.5: want = 0.9 if vertical_speed > 0.0 else 0.15
	else: want = (_ss(0.04, 0.42, back) * 0.85 - _ss(0.05, 0.5, -back) * 0.12) if f.fore else (_ss(0.10, 0.55, back) * 0.95 - _ss(0.1, 0.5, -back) * 0.10)
	want = lerpf(want, -1.12 if f.fore else -0.98, lie); if not f.fore: want = lerpf(want, -0.98, sit)
	if swp > 0.0: want = lerpf(want, lerpf(1.15, -1.15, _ss(0.10, 0.21, bt)) if bt < 0.27 else lerpf(-1.15, 0.7, _ss(0.27, 0.42, bt)) * (1.0 - _ss(0.48, 0.70, bt)), swp)      # hanging, then in line with the arm, then hooked
	if f.fore: want = lerpf(want, 0.55, grab)
	want = lerpf(want, 0.75 if f.fore else 0.55, down)
	f.tilt = _damp(f.tilt, want, 45.0 if swp > 0.0 else 28.0 if v > 5.0 else 18.0, dt)
	var meta := fy * (Basis(Vector3.RIGHT, -f.tilt) * (_rest[b[2]] - _rest[b[3]]))
	if rest_pose > 0.0: ball.y -= 0.0
	f.free = _damp(f.get("free", 0.0), smoothstep(0.0, 0.25, f.t) * smoothstep(1.0, 0.8, f.t) if f.swing and _air < 0.1 and grab < 0.05 and swp <= 0.0 and rest_pose < 0.05 and down <= 0.0 else 0.0, 16.0 if v < 5.0 else 26.0, dt)
	if f.free > 0.02:
		var under: float = ((f.pos as Vector3).y - _probe(f.pos).y) / size - 0.015
		var hung := _hang(ball, meta, root, (f.l1 + f.l2) * lerpf(0.50, 0.40, _ss(4.0, 8.0, v)), maxf(under, 0.0)); ball = ball.lerp(hung[0], f.free); meta = meta.lerp(hung[1], f.free).normalized() * meta.length()
	var ankle := ball + meta
	# ---- two-bone IK, elbow back / knee forward
	var d := ankle - root; var l1: float = f.l1; var l2: float = f.l2
	var slack := 0.03 + 0.07 * _ss(0.08, 0.35, absf(_slope))      # on a hill he stretches through the wrist and heel before he crouches
	if f.swing and f.t > 0.7 and _air < 0.1 and grab < 0.05 and swp <= 0.0 and down <= 0.0: _over = maxf(_over, d.length() - (l1 + l2) * 0.992 - slack)      # crouch before the paw lands, not after
	if not f.swing and grab < 0.05 and swp <= 0.0 and down <= 0.0:
		_over = maxf(_over, d.length() - (l1 + l2) * 0.992 - slack); ankle = ball + _roll(meta, root - ball, (l1 + l2) * 0.995); d = ankle - root
	var dist := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.997)
	var u := d.normalized(); ankle = root + u * dist
	var tuck := _ss(0.72, 0.42, dist / (l1 + l2)) * (1.0 - rest_pose) * (1.0 - grab) * (1.0 - 0.8 * _ss(5.0, 8.0, v))      # a folded elbow lies against the chest
	var pole := Vector3(f.side * (0.10 + 0.25 * lie - 0.34 * tuck), 0, 1) if f.fore else Vector3(f.side * (0.16 + 0.55 * lie + 0.45 * sit), 0.15 * rest_pose, -1)
	if swp > 0.0: pole = pole.lerp(Vector3(f.side * 0.12, -1.0, 0.35), swp * _ss(0.06, 0.16, bt))      # the elbow stays low, under the paw
	if down > 0.0: pole = pole.lerp(trunk * pole, down)
	pole = (pole - u * pole.dot(u)).normalized()
	var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var knee := root + u * x + pole * sqrt(maxf(l1 * l1 - x * x, 0.0))
	var side := u.cross(pole) if f.fore else pole.cross(u)
	if side.dot(own) < 0.0: side = -side
	_aim(b[0], b[1], knee, side); _pos[b[1]] = knee
	_aim(b[1], b[2], ankle, side); _pos[b[2]] = ankle
	var ball2: Vector3 = ankle + (ball - ankle).normalized() * f.l3
	_aim(b[2], b[3], ball2, fy.x.lerp(side, 0.3)); _pos[b[3]] = ball2
	# ---- toes stay flat on the slope while loaded, and dangle in flight
	f.lay = ((f.get("lay", Vector3.UP) as Vector3).lerp(f.normal, 1.0 - exp(-22.0 * dt))).normalized(); var n: Vector3 = (gi.basis * (f.lay as Vector3)).normalized()
	var flat := Basis(Quaternion(Vector3.UP, n)) * fy
	var curl := 0.0
	if f.swing: curl = -f.tilt * 0.75
	if swp > 0.0: curl = lerpf(curl, 0.55 * _hit * (1.0 - 2.4 * _ss(0.25, 0.32, bt)) - 0.7 * _draw, swp); flat = flat * Basis(Vector3.BACK, -f.side * 0.75 * _hit * swp)      # the sole turns inwards
	if f.fore and grab > 0.0: curl = lerpf(curl, -0.35, grab)
	f.curl = _damp(f.get("curl", 0.0), curl, 30.0, dt)
	_bas[b[3]] = flat * Basis(Vector3.RIGHT, f.curl)

# ==================================================================== head
## Everything about head and mouth.
func _update_head(dt: float, g: Transform3D, ph: float, v: float, walk_w: float, trot_w: float, gal: float, move_w: float, rest_pose: float, pitch: float, flex: float, env: float) -> void:
	_messy(dt)
	var l := (g.basis.inverse() * look_dir).normalized()
	var ly := clampf(atan2(-l.x, -l.z), -1.25, 1.25) * lerpf(1.0, 0.35, _ss(3.0, 9.0, v)); var lp := clampf(asin(clampf(l.y, -1, 1)), -0.5, 0.55)
	if absf(atan2(-l.x, -l.z)) > 2.3: ly = 0.0                         # nobody can look straight behind
	ly += _curve * 0.7
	ly = lerpf(ly, -carry_side * 0.50, carry); lp = lerpf(lp, 0.0, carry)
	_look.x = _damp(_look.x, ly, 4.5, dt); _look.y = _damp(_look.y, lp, 4.5, dt)
	var nod := (sin(2.0 * ph - 0.6) * 0.045 * walk_w + sin(2.0 * ph) * 0.02 * trot_w + sin(ph - TAU * 0.10) * 0.07 * gal) * move_w
	# neck carriage relative to neutral: level when walking, stretched out when galloping, low when stalking
	var neck := -0.16 * walk_w * move_w - 0.12 * trot_w - 0.26 * gal - 0.42 * stalk + 0.05 * (1.0 - move_w) + 0.22 * lie + 0.10 * sit
	neck += -0.62 * feed + grab * (lerpf(-0.62, -0.42, grab_lift) + sin(_time * 9.0) * 0.05) + (sin(_time * 5.0) * 0.07 + sin(_time * 1.7) * 0.05) * feed * float(chewing) + _pull * (0.30 + 0.04 * sin(_time * 23.0))
	neck += carry * (-lerpf(0.44, 0.50, carry_load) + sin(2.0 * ph) * 0.05 * carry_load * move_w)
	var r1 := _ss(0.0, 0.45, _roar) * (1.0 - _ss(0.45, 0.9, _roar)) if _roar >= 0.0 else 0.0
	neck += env * 0.02 - r1 * 0.25 + env * sin(_roar * 24.0) * 0.006
	neck -= 0.30 * _brace() + 0.85 * bow; var tw := _twist(0.0)
	neck -= (0.24 * menace + 0.30 * cower) * (1.0 - grab) - 0.05 * menace * sin(_time * 1.9) + grab * menace * (0.16 * sin(_time * 6.1) - 0.10) - maul * (0.10 * sin(_time * 11.0) - 0.05)
	_knock_v += (-_knock * 150.0 - _knock_v * 15.0) * dt; _knock = clampf(_knock + _knock_v * dt, -0.75, 0.75); var dodge := grab * menace * 0.22 * sin(_time * 4.7) + maul * 0.24 * sin(_time * 15.0)
	var base := lerpf(pitch, 0.0, 0.55) + neck + nod
	var c: int = _id.chest; neck += 0.10 * _draw - 0.05 * _hit; var away := -_paw * (0.10 * _hit + 0.05 * _draw)      # behind a blow the head is drawn back and out of the way
	var n1 := _bas[c].slerp(_euler(base, _look.x * 0.30 + 0.07 * tw - away * 0.6 + 0.35 * _knock + 0.4 * dodge, 0.40 * _twist(0.06) + away + 0.30 * _knock), 0.8); var n2 := _euler(base * 1.05 + _look.y * 0.25, _look.x * 0.62 + 0.10 * tw + 0.65 * _knock + 0.7 * dodge, 0.62 * _twist(0.03) + 0.45 * _knock)
	var fe := _ss(0.0, 1.0, fell); var lift := (1.0 - limp) * (0.30 + 0.16 * thrash * sin(_time * 5.2)); var lay := _bas[c] * Basis(Vector3.RIGHT, -lift * lerpf(-0.3, 1.0, belly)) * Basis(Vector3.UP, fell_side * 0.10)
	if fe > 0.0: n1 = Basis(n1.get_rotation_quaternion().slerp(lay.get_rotation_quaternion(), fe)); n2 = Basis(n2.get_rotation_quaternion().slerp((lay * Basis(Vector3.RIGHT, -lift * lerpf(-0.3, 0.9, belly))).get_rotation_quaternion(), fe))
	_child(_id.neck1, c, n1)
	_child(_id.neck2, _id.neck1, n2)
	var hp := -0.10 * walk_w * move_w + 0.10 * gal + _look.y * 0.8 - nod * 0.7 + stalk * 0.14 + env * 0.20 - r1 * 0.2
	var hb := _euler(hp + 0.10 * _pull + 0.16 * menace * (1.0 - grab), _look.x + 0.34 * _pull * sin(_time * 8.5) + 0.9 * _knock + dodge, -_look.x * 0.06 + env * sin(_time * 31.0) * 0.008 + 0.85 * tw + tilt + 0.55 * _knock + 0.5 * dodge)
	if fe > 0.0: var free := _bas[_id.neck2] * Basis(Vector3.RIGHT, -0.25 * belly * (1.0 - limp)); hb = Basis(hb.get_rotation_quaternion().slerp(free.get_rotation_quaternion(), fe * lerpf(0.62, 1.0, limp)))
	_child(_id.head, _id.neck2, hb)
	# jaw: closed, panting, or roaring
	var pant := exertion * _ss(0.35, 0.7, exertion) * (0.20 - 0.05 * cos(_breath))
	_jaw = _damp(_jaw, maxf(pant * (1.0 - carry), maxf(carry * 0.30, maxf(env * (0.86 + 0.05 * sin(_time * 22.0)), grab * 0.34 + maxf(sin(minf(snarl, 1.0) * PI) * 0.36, maxf(menace * (0.17 + 0.05 * sin(_time * 2.3) + 0.20 * grab * absf(sin(_time * 5.3))), cower * 0.34)) * (1.0 - carry) * (1.0 - maul) + maul * 0.30 + limp * 0.10 + feed * (0.16 + (0.13 * sin(_time * 7.5) if chewing else 0.0))))), 14.0, dt)
	var h := _bas[_id.head]
	_child(_id.jaw, _id.head, h * Basis(Vector3.RIGHT, -_jaw))
	_blink -= dt
	if _blink < -0.18: _blink = randf_range(1.8, 6.0)
	var lid := sin(clampf(-_blink / 0.18, 0, 1) * PI) if _blink < 0.0 else 0.0
	lid = maxf(maxf(lid, env * 0.55 + lie * 0.18), maxf(_brace() * 0.95, maxf(calm * (0.66 + 0.22 * sin(_time * 0.8)), maxf(limp, 0.30 * maxf(menace, cower)))))
	if _shine == null: _shine = Eyeshine.on(skel, Vector3(0.086, 1.0502, -1.138), 0.0165)
	var open := snappedf(1.0 - smoothstep(0.35, 0.85, lid), 0.1); if open != _open_was: _open_was = open; _shine.set_instance_shader_parameter("open", open)
	var eye := Basis(Vector3.UP, clampf(ly - _look.x, -0.25, 0.25)) * Basis(Vector3.RIGHT, clampf(lp - _look.y, -0.2, 0.2))
	for s in ["L", "R"]:
		var sg := 1.0 if s == "R" else -1.0
		_child(_id["lid_" + s], _id.head, h * Basis(Vector3.RIGHT, -lid * 1.15)); _child(_id["eye_" + s], _id.head, h * eye)
		var flick := maxf(0.0, sin(_time * 1.3 + sg * 2.1) - 0.965) * 9.0
		flick += _twist(-0.04) * sg * 0.9; var ear := env * 0.75 + _brace() * 0.4 + maxf(snarl * 0.8, maxf(menace * 0.95, cower * 1.15)) + stalk * 0.35 + gal * 0.45 + calm * 0.3
		_child(_id["ear_" + s], _id.head, h * Basis(Vector3.UP, sg * -(ear * 0.7 + flick)) * Basis(Vector3.RIGHT, ear * 0.55))

# ==================================================================== tail, mane, output
## The tail is a chain with weight: every joint has a direction it wants, and swings towards it like a spring, loose at the tip and firm
## at the root, so a movement starts at the hips and runs out through the tuft a moment later. How it is carried depends on the mood.
## Degrees above the horizon, from the root to the tip:
const CARRY := {
	stand = [-36.0, -52.0, -66.0, -72.0, -62.0, -40.0, -16.0], walk = [-32.0, -48.0, -60.0, -62.0, -52.0, -28.0, -6.0], trot = [-22.0, -36.0, -46.0, -46.0, -34.0, -14.0, 6.0],
	run = [6.0, 14.0, 6.0, -8.0, -16.0, -10.0, 4.0], stalk = [-30.0, -34.0, -24.0, -12.0, -4.0, 0.0, 8.0], rest = [-50.0, -46.0, -40.0, -34.0, -28.0, -22.0, -16.0],
	air = [2.0, 16.0, 18.0, 10.0, -2.0, -14.0, -20.0], angry = [-22.0, -32.0, -32.0, -24.0, -12.0, 2.0, 16.0], afraid = [-76.0, -98.0, -110.0, -106.0, -95.0, -80.0, -70.0],
	mark = [70.0, 84.0, 80.0, 70.0, 58.0, 46.0, 34.0], dead = [-55.0, -60.0, -60.0, -60.0, -60.0, -60.0, -60.0]}
var _taild: Array[Vector3] = []; var _tailv: Array[Vector3] = []; var _tail_vel := Vector3.ZERO      # where each joint points, how fast it swings, how fast the root goes
var _tail_own := randf() * 40.0      # no two lions swing in time
var _tail_side := 1.0 if randf() < 0.5 else -1.0      # to which side he lays it when he rests
var _act := 0; var _act_t := 0.0; var _act_side := 1.0; var _act_next := 2.0; var _lash := 0.0      # 1 the tip flicks, 2 a swish at the flies, 3 the tip lifts and slaps the ground
func _update_tail(dt: float, g: Transform3D, v: float, gal: float, move_w: float) -> void:
	var t0: int = _id.tail1; var step := minf(dt, 0.045)
	var pb := _bas[_id.pelvis]; var root := g * (_pos[_id.pelvis] + pb * (_rest[t0] - _rest[_id.pelvis]))
	var vel := (root - _tailp[0]) / maxf(dt, 1e-4); if vel.length() > 25.0: vel = _tail_vel
	var acc := ((vel - _tail_vel) / maxf(dt, 1e-4)).limit_length(26.0); _tail_vel = _tail_vel.lerp(vel, 1.0 - exp(-22.0 * dt)); _tailp[0] = root
	var rest := maxf(sit, lie); var still := (1.0 - move_w) * (1.0 - limp); var ph := phase * TAU; var t := _time + _tail_own; var trot := _ss(2.2, 3.2, v)
	mark = maxf(mark - dt / 2.4, 0.0); var up := smoothstep(0.0, 0.25, mark) * smoothstep(1.0, 0.8, mark); _lash += dt * lerpf(3.6, 5.2, 0.5 + 0.5 * sin(t * 0.9))
	# now and then it does something of its own
	_act_next -= dt; if _act: _act_t += dt; if _act_t > [0.0, 0.5, 1.7, 0.55][_act]: _act = 0
	if _act_next <= 0.0:
		_act_t = 0.0; _act_side = 1.0 if randf() < 0.5 else -1.0; _act_next = randf_range(0.7, 2.0) if stalk > 0.5 else randf_range(2.2, 7.5)
		_act = 0 if limp > 0.1 or gal > 0.3 else 3 if rest > 0.5 else 1 if stalk > 0.5 or move_w > 0.5 or randf() < 0.45 else 2
	var flick := sin(PI * clampf(_act_t / 0.5, 0.0, 1.0)) if _act == 1 else 0.0; var slap := smoothstep(0.0, 0.16, _act_t) * smoothstep(0.36, 0.28, _act_t) if _act == 3 else 0.0; var swish := smoothstep(0.0, 0.25, _act_t) * smoothstep(1.7, 1.2, _act_t) if _act == 2 else 0.0
	var face := (g.basis.orthonormalized() * pb).get_euler().y; var lean := clampf(-_slope, -0.6, 0.6)      # on a hill the root goes with the back, the rest hangs
	var g0 := _probe(_tailp[1]).y; var g1 := _probe(_tailp[4]).y; var g2 := _probe(_tailp[7]).y; var before := Vector3.ZERO
	for i in 7:
		var k := i / 6.0; var a := t0 + i
		var e: float = lerpf(lerpf(lerpf(CARRY.stand[i], CARRY.walk[i], move_w), CARRY.trot[i], trot * move_w), CARRY.run[i], gal)
		e = lerpf(e, CARRY.stalk[i], stalk * (1.0 - rest)); e = lerpf(e, CARRY.air[i], _air); e = lerpf(e, CARRY.rest[i], rest); e = lerpf(e, CARRY.angry[i], menace * (1.0 - rest)); e = lerpf(e, CARRY.afraid[i], cower); e = lerpf(e, CARRY.mark[i], up); e = lerpf(e, CARRY.dead[i], maxf(limp, fell * (1.0 - thrash)))
		e += rad_to_deg(lean) * lerpf(0.9, 0.0, k) * (1.0 - rest) + sin(ph + 1.0 - k * 2.0) * 15.0 * gal * (0.25 + 0.75 * k) + sin(ph * 2.0 - k * 1.6) * 5.0 * k * move_w * (1.0 - gal) + flick * 34.0 * k * k + slap * 70.0 * _ss(0.35, 0.9, k)
		var y := sin(ph - k * 2.0) * (0.07 + 0.24 * k) * move_w * (1.0 - 0.75 * gal) * (1.0 - 0.6 * stalk)                                           # in step with the hips
		y += (sin(t * 0.83 - k * 1.5) + 0.6 * sin(t * 0.37 + 1.0 - k * 0.8)) * (0.04 + 0.17 * k) * still * (1.0 - rest) * (1.0 - 0.7 * stalk)       # idle
		y += _act_side * (flick * 1.15 * _ss(0.45, 1.0, k) + swish * sin(_act_t * TAU / 0.85 - k * 1.5) * (0.14 + 0.62 * k))
		y += menace * (1.0 - cower) * (0.10 + 0.52 * k) * sin(_lash - k * 1.8) + thrash * fell * (0.2 + 0.5 * k) * sin(t * 7.0 - k * 1.6)
		y += _tail_side * rest * lerpf([0.10, 0.36, 0.72, 1.05, 1.35, 1.60, 1.80][i], [0.05, 0.16, 0.32, 0.50, 0.66, 0.80, 0.92][i], lie) - (_curve * lerpf(0.9, 2.1, gal) + _paw * 0.26 * (_hit - _draw)) * k + _twist(0.34 + 0.12 * k) * (0.5 + 0.9 * k)
		var er := deg_to_rad(clampf(e, -125.0, 95.0)); var want := Basis(Vector3.UP, face) * Vector3(sin(y) * cos(er), sin(er), cos(y) * cos(er))
		var d := _taild[i]; var w := _tailv[i]; var hard := lerpf(230.0, 62.0, k) * lerpf(1.0, 0.35, limp) * lerpf(1.0, 1.7, maxf(menace, flick)); var goal := (want + before * 0.55).normalized()
		w += ((goal - d) * hard - w * 2.0 * sqrt(hard) * lerpf(0.85, 0.42, k) - acc * 0.42 * (0.3 + 0.7 * k)) * step; w -= d * w.dot(d); d = (d + w * step).normalized()
		var long: float = _tail_tip[a].distance_to(_rest[a]) * size; var floor_ := (lerpf(g0, g1, k * 2.0) if k < 0.5 else lerpf(g1, g2, k * 2.0 - 1.0)) + lerpf(0.045, 0.028, k) * size; var dip := (floor_ - _tailp[i].y) / long
		if d.y < dip:                                              # it lies on the ground and slides over it
			var flat := Vector2(d.x, d.z); if flat.length() < 0.05: flat = Vector2(want.x, want.z) + Vector2(sin(face), cos(face)) * 0.05
			dip = clampf(dip, -0.98, 0.98); flat = flat.normalized() * sqrt(1.0 - dip * dip); d = Vector3(flat.x, dip, flat.y); w.y = maxf(w.y, 0.0); w *= exp(-3.0 * step)
		before = d - want; _taild[i] = d; _tailv[i] = w.limit_length(24.0); _tailp[i + 1] = _tailp[i] + d * long
	var gi := g.affine_inverse()
	for i in 7:
		var a := t0 + i; var d := gi.basis * (_tailp[i + 1] - _tailp[i])
		_pos[a] = gi * _tailp[i]
		var s := Vector3.UP.cross(Vector3(d.x, 0, d.z)) if Vector2(d.x, d.z).length() > 0.01 else Vector3.RIGHT
		_bas[a] = _frame(d, Vector3.RIGHT if s.x < 0.2 else s) * _frame(_tail_tip[a] - _rest[a], Vector3.RIGHT).transposed()

func _update_hair(dt: float, g: Transform3D, vel: Vector3) -> void:
	var acc := (vel - _last_vel) / maxf(dt, 1e-3); _last_vel = vel
	var bounce := Vector3(0, (_pos[_id.chest].y - _rest[_id.chest].y) * -0.8, 0)
	var target := g.basis.inverse() * (-vel * 0.055 - acc.limit_length(20.0) * 0.008) + bounce
	_sway_v += ((target - _sway) * 90.0 - _sway_v * 9.0) * dt; _sway = (_sway + _sway_v * dt).limit_length(0.95)
	for i in range(1, 4): _hair_mats[i].set_shader_parameter("sway", _sway + Vector3([0.0, 1.5, 0.85, 1.0][i] * -_twist([0.0, 0.12, 0.05, 0.40][i]), 0.0, 0.0))
	if _shake >= 0.0 or _rolled: _rolled = _shake >= 0.0; var b := _brace(); for i in 2: _hair_mats[i].set_shader_parameter("skin", Vector2(_shake * TAU * 4.3, b * smoothstep(1.7, 1.2, _shake)))

func _apply() -> void:
	if _roar >= 0.0:
		_roar += get_physics_process_delta_time() * _rate
		if _roar > _voice.size() / 20.0: _roar = -1.0
	snarl = maxf(snarl - get_physics_process_delta_time() / 1.1, 0.0)
	for f in _feet: if f.get("blow", -1.0) >= 0.0: f.blow += get_physics_process_delta_time(); if f.blow > SWIPE_TIME: f.blow = -1.0
	if _swipe >= 0.0:
		_swipe += get_physics_process_delta_time()
		if _swipe > SWIPE_TIME: _swipe = -1.0; for i in 4: if _feet[i].fore and _feet[i].side == _paw and not _feet[i].swing and grounded: paw_landed.emit(i, _feet[i].pos, 0.3)
	var big := (1.0 + 0.30 * _young) * (1.0 + 0.045 * float(genes.get("head", 0.0))); var e := Vector3.ONE * (1.0 + 0.17 * float(genes.get("ears", 0.0))); skel.set_bone_pose_scale(_id.ear_L, e); skel.set_bone_pose_scale(_id.ear_R, e)
	#     # cubs have large heads
	skel.set_bone_pose_scale(_id.head, Vector3.ONE * big)
	for i in _pos.size():
		var pi := _parent[i]
		if pi < 0:
			skel.set_bone_pose_position(i, _pos[i]); skel.set_bone_pose_rotation(i, _bas[i].get_rotation_quaternion())
		else:
			var inv := _bas[pi].orthonormalized().transposed()
			skel.set_bone_pose_position(i, inv * (_pos[i] - _pos[pi])); skel.set_bone_pose_rotation(i, (inv * _bas[i]).orthonormalized().get_rotation_quaternion())
