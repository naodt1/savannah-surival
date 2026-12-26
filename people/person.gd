class_name Person
extends Node3D
## One villager of the homestead: looks (a seed decides body, face, skin, cloth, beads) and everything the body does.
## Origin between the soles, faces -Z, real size. The owner moves the node; in "walk", "run" and "herd" the feet stay where they touched the ground.
signal landed                                  # "jump": the feet touch the ground again
signal released(from: Transform3D)             # "throw": the spear leaves the hand, -Z along its flight
var pace := 0.0                                # metres per second
var beat := 0.0: set = _fed                    # shared rhythm; whole numbers are landings. Runs on by itself when nobody sets it
var who := "man"; var doing := "stand"; var held := ""

const MODEL := {moran = "moran", man = "man", elder = "elder", woman = "woman", old_woman = "woman", girl = "girl", boy = "boy"}
const BONES: Array[String] = ["clav", "uarm", "farm", "twist", "hand", "thumb1", "thumb2", "index1", "index2", "rest1", "rest2", "thigh", "shin", "foot", "toe"]
const FAR := 300.0
# a pose is a row of numbers, so that any two can be blended
enum {PX, PY, PZ, PP, PW, PR, SP, SW, SR, NP, NW, NR, HP, HW, HR, JAW, SMILE, DX, DY, DZ, PLANT, TX, TZ, SLIDE, ARM}
enum {CU, CF, SF, SA, ST, EL, PRO, WF, WD, GRIP, IK, IX, IY, IZ, ARM_N}            # collar bone up, forward; arm forward, out, turned; elbow; forearm; wrist; fist; a place for the hand
enum {FX, FY, FZ, FP, FW, KO, TOE, LEG_N}      # ankle from its place at rest; heel up; foot turned out; knee out; toes flat
const LEG := ARM + 2 * ARM_N; const N := LEG + 2 * LEG_N
class Half:
	var s := 1.0; var b: Array[int] = []; var p: Array[Vector3] = []; var qu := Quaternion(); var qf := Quaternion(); var qh := Quaternion(); var u := Vector3.ZERO; var palm := Vector3.ZERO; var grip := Vector3.ZERO; var curl := Vector3.ZERO; var thumb := Vector3.ZERO
	var l1 := 0.0; var l2 := 0.0; var a1 := 0.0; var a2 := 0.0; var pin := Vector3.INF; var off := Vector3.ZERO; var stance := false; var knee := Vector3.ZERO; var ankle := Vector3.ZERO; var hand := Transform3D(); var ground := 0.0; var t1 := Basis(); var t2 := Basis()
static var _scenes := {}
static var _things := {}
var _sk: Skeleton3D; var _skin: MeshInstance3D; var _wear: MeshInstance3D; var _light: MeshInstance3D; var _prop: MeshInstance3D; var _side: Array[Half] = []; var _rest: Array[Vector3] = []
var _p := PackedFloat32Array(); var _from := PackedFloat32Array(); var _now := PackedFloat32Array(); var _mix := 1.0; var _mix_t := 0.35
var _t := 0.0; var _since := 0.0; var _seed := 0.0; var _own_beat := 9.0; var _rate := 1.1; var _phase := 0.0; var _skip := 0; var _debt := 0.0; var _sent := false
var _look := Vector3.INF; var _gaze := Vector2.ZERO; var _eyes := Vector2.ZERO; var _blink := 0.0; var _next_blink := 1.0; var _glance := Vector2.ZERO; var _next_glance := 0.0
var _cloth := Vector3.ZERO; var _cloth_v := Vector3.ZERO; var _braid := Vector3.ZERO; var _braid_v := Vector3.ZERO; var _was := Vector3.INF; var _was_v := Vector3.ZERO
var _world: Object; var _stoop := 0.0; var _she := false; var _young := false; var _size := 1.0; var _leg := 0.9; var _hop := 1.0; var _drop := 0.0; var _smile := 0.0

static func make(kind: String, sd: int) -> Person:
	var p := Person.new(); p.who = kind if MODEL.has(kind) else "man"; p._build(sd); return p
func act(what: String, blend := 0.35) -> void:
	if what == doing and what != "throw": return
	_from = _now.duplicate(); _mix = 0.0; _mix_t = maxf(blend, 0.01); doing = what; _since = 0.0; _sent = false; _prop.visible = held != ""
	for s in _side: s.pin = Vector3.INF
func hold(thing: String) -> void:
	held = thing if thing in ["stick", "spear", "rungu", "calabash"] else ""; _prop.visible = held != ""
	if held != "": _prop.mesh = _thing(held)
func look_at_point(p: Vector3) -> void: _look = p
func look_away() -> void: _look = Vector3.INF
## Speaks: how far the mouth is open and its shape, both 0 .. 1. To be told again every moment.
func mouth(open: float, shape: float) -> void: _say = Vector2(open, shape); _said = 0.12
var _say := Vector2(0.0, 0.5); var _said := 0.0; var _lips := Vector2(0.0, 0.5)
func feet(world: Object) -> void: _world = world
func _fed(v: float) -> void:
	var d := v - beat
	if d > 0.0 and d < 0.5 and _own_beat > 0.001: _rate = lerpf(_rate, clampf(d / _own_beat, 0.5, 2.0), 0.1)
	if floorf(v) > floorf(beat) and doing == "jump" and _since > 0.6: landed.emit()
	beat = v; _own_beat = 0.0

# ------------------------------------------------ looks
func _build(sd: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash("%s%d" % [who, sd]); _seed = r.randf() * 100.0; _she = who in ["woman", "old_woman", "girl"]; _young = who in ["girl", "boy"]; var old := who in ["elder", "old_woman"]
	var file: String = MODEL[who]
	if not _scenes.has(file): _scenes[file] = load("res://people/%s.scn" % file)
	_sk = (_scenes[file] as PackedScene).instantiate(); add_child(_sk); _skin = _sk.get_node("Skin"); _wear = _sk.get_node("Wear"); _light = _sk.get_node("Far")
	_size = r.randf_range(0.95, 1.045) if not _young else r.randf_range(0.84, 1.08); _sk.scale = Vector3.ONE * _size; _stoop = r.randf_range(0.10, 0.22) if old else 0.0; _hop = r.randf_range(0.84, 1.0); _t = r.randf() * 50.0; _phase = r.randf(); _smile = r.randf_range(0.0, 0.35)
	for i in _sk.get_bone_count(): _rest.append(_sk.get_bone_global_rest(i).origin)
	for k in 2:
		var s := Half.new(); s.s = 1.0 if k else -1.0
		for nm in BONES: var b := _sk.find_bone(nm + ("_R" if k else "_L")); s.b.append(b); s.p.append(_rest[b])
		var p := s.p; s.qu = Quaternion((p[2] - p[1]).normalized(), Vector3.DOWN); s.qf = Quaternion((p[4] - p[2]).normalized(), Vector3.DOWN); var d := (p[9] - p[4]).normalized(); s.qh = Quaternion(d, Vector3.DOWN)
		var palm := Vector3(-s.s, 0, 0); s.palm = (palm - d * palm.dot(d)).normalized(); s.u = ((p[7] - p[9]) - d * (p[7] - p[9]).dot(d)).normalized(); s.curl = d.cross(s.palm).normalized(); s.thumb = (p[6] - p[5]).normalized().cross(s.palm * 0.7 - s.u * 0.7).normalized(); s.grip = p[9] + d * 0.012 + s.palm * 0.026 * (p[9] - p[4]).length() / 0.09
		s.l1 = p[11].distance_to(p[12]); s.l2 = p[12].distance_to(p[13]); s.a1 = p[1].distance_to(p[2]); s.a2 = p[2].distance_to(p[4]); s.t1 = _frame((p[12] - p[11]).normalized(), Vector3.FORWARD).transposed(); s.t2 = _frame((p[13] - p[12]).normalized(), Vector3.FORWARD).transposed(); _side.append(s)
	_leg = _side[0].l1 + _side[0].l2; _p.resize(N); _from.resize(N); _now.resize(N); _prop = MeshInstance3D.new(); _prop.visible = false; _prop.visibility_range_end = 160.0; _sk.add_child(_prop); _dress(r, old)
	doing = "stand"; _stand(); _now = _p.duplicate(); _from = _p.duplicate(); _pose()
func _dress(r: RandomNumberGenerator, old: bool) -> void:
	var f := r.randf(); var tone := Color(0.150, 0.068, 0.038).lerp(Color(0.058, 0.027, 0.017), f); tone = tone.lerp(Color(0.13, 0.055, 0.028), r.randf() * 0.35); var age := r.randf_range(0.72, 1.0) if old else (0.0 if _young else (r.randf_range(0.05, 0.25) if who == "moran" else r.randf_range(0.2, 0.5)))
	var ochre := who == "moran"; var hair := Color(0.012, 0.010, 0.009)
	var stubble := 0.12 if _she else (0.75 if who in ["man", "boy"] else 0.35); if old: stubble *= 0.6
	_skin.set_instance_shader_parameter("tone", Vector4(tone.r, tone.g, tone.b, age)); _skin.set_instance_shader_parameter("hair", Vector4(hair.r, hair.g, hair.b, stubble)); _skin.set_instance_shader_parameter("face", Vector4(0.0 if _she or _young or who == "moran" else r.randf_range(0.0, 0.6), r.randf_range(0.3, 0.8), r.randf_range(0.3, 0.9), 0.0))
	var sh := {nose = r.randf_range(0.25, 1.0), lips = r.randf_range(0.0, 0.7), jaw = r.randf_range(0.0, 0.8 if not _she else 0.3), cheeks = r.randf_range(0.0, 0.7 if _she or _young else 0.35), lean = r.randf_range(0.55, 1.0) if old else (0.0 if _she or _young else r.randf_range(0.0, 0.45)), heavy = r.randf_range(0.0, 0.55) if who in ["woman", "old_woman"] else (0.0 if who != "man" else r.randf_range(0.0, 0.35))}
	if old: sh.cheeks = 0.0
	for k: String in sh: _skin.set("blend_shapes/" + k, sh[k])
	_wear.set("blend_shapes/heavy", sh.heavy)
	# cloth: red above all, checked with black or blue; some blue and purple. Women: strong plain or printed colours
	var red := Color(0.62, 0.035, 0.03).lerp(Color(0.72, 0.09, 0.03), r.randf()); var navy := Color(0.05, 0.07, 0.34); var ink := Color(0.03, 0.025, 0.035)
	var shuka := [[red, 1, ink], [red, 2, navy], [red, 4, ink], [red, 0, red], [red, 3, navy], [navy.lightened(0.06), 2, red], [Color(0.30, 0.05, 0.36), 1, Color(0.62, 0.05, 0.08)], [red, 2, ink], [Color(0.70, 0.10, 0.22), 4, navy]]
	var print_ := [[Color(0.75, 0.30, 0.02), 6, Color(0.75, 0.70, 0.55)], [Color(0.05, 0.16, 0.55), 7, Color(0.80, 0.76, 0.66)], [Color(0.55, 0.04, 0.32), 6, Color(0.85, 0.55, 0.08)], [red, 6, Color(0.82, 0.76, 0.62)], [Color(0.02, 0.32, 0.28), 7, Color(0.80, 0.42, 0.05)], [Color(0.34, 0.07, 0.45), 5, Color(0.60, 0.06, 0.12)], [Color(0.80, 0.52, 0.03), 7, Color(0.55, 0.04, 0.04)]]
	var a: Array = (print_ if _she else shuka)[r.randi() % 7]; var b: Array = shuka[r.randi() % 9]
	if _she and r.randf() < 0.4: b = print_[r.randi() % 7]; b = [b[0], 0, b[2]]
	if not _she and b[0] == a[0] and b[1] == a[1]: b = shuka[(shuka.find(b) + 4) % 9]
	var all := pow(2, 16) as int - 1; var off := []
	match who:
		"moran":
			hair = Color(0.21, 0.052, 0.018).lerp(Color(0.10, 0.030, 0.014), r.randf())
			for i in [3, 4, 5, 7, 9, 10]: if r.randf() < 0.28: off.append(i)
		"man": for i in [2, 5, 8, 9]: if r.randf() < 0.35: off.append(i)
		"elder": for i in [5, 8, 11]: if r.randf() < 0.45: off.append(i)
		"woman": for i in [4, 7, 10]: if r.randf() < 0.22: off.append(i)
		"old_woman": for i in [3, 5, 7, 10]: if r.randf() < 0.5: off.append(i)
		_: for i in [3, 5, 6, 7, 8]: if r.randf() < 0.4: off.append(i)
	for i: int in off: all &= ~(1 << i)
	var straw := 1.0 if r.randf() < 0.5 else 0.0
	for m in [_wear, _light]:
		m.set_instance_shader_parameter("cloth_a", Color(a[0], (a[1] as int) / 16.0)); m.set_instance_shader_parameter("cloth_b", a[2]); m.set_instance_shader_parameter("cloth_c", Color(b[0], (b[1] as int) / 16.0)); m.set_instance_shader_parameter("cloth_d", b[2])
		m.set_instance_shader_parameter("hair_c", Vector4(hair.r, hair.g, hair.b, straw)); m.set_instance_shader_parameter("skin_c", Vector4(tone.r, tone.g, tone.b, 0)); m.set_instance_shader_parameter("pieces", all); m.set_instance_shader_parameter("seed", floorf(_seed))
	if ochre: _skin.set_instance_shader_parameter("hair", Vector4(0.10, 0.03, 0.014, 0.85))
	var ir := Color(0.050, 0.020, 0.009).lerp(Color(0.020, 0.009, 0.005), r.randf()); _skin.set_instance_shader_parameter("iris", Vector3(ir.r, ir.g, ir.b))

# ------------------------------------------------ time
func _physics_process(dt: float) -> void:
	_own_beat += dt; _since += dt
	if _own_beat > 0.15: # nobody beats the time: keep it alone
		var was := beat; _rate = 1.08; var keep := _own_beat; beat = was + dt * _rate; _own_beat = keep
	if doing == "throw" and not _sent and _since > 0.62: _update(dt); _let_go()
	var cam := get_viewport().get_camera_3d(); if cam == null or not is_visible_in_tree(): return
	var gap := cam.global_position.distance_to(global_position) * cam.fov / 70.0; _debt += dt; _skip -= 1
	if _skip > 0 or gap > FAR: return
	if gap > 14.0 and not (cam.is_position_in_frustum(global_position + Vector3.UP * 0.9) or cam.is_position_in_frustum(global_position + Vector3.UP * 2.2)): return
	_skip = 1 if gap < 28.0 else (2 if gap < 60.0 else (4 if gap < 120.0 else 8)); _update(minf(_debt, 0.2)); _debt = 0.0
func _update(dt: float) -> void:
	_t += dt; _p.fill(0.0); _p[DY] = 1.0
	match doing:
		"walk", "run", "herd": _go(dt)
		"jump": _jump()
		"sway": _sway()
		"talk": _talk()
		"sit": _sit()
		"squat": _squat()
		"lean": _lean()
		"shout": _shout()
		"throw": _throw()
		"point": _point()
		"wave": _wave()
		_: _stand()
	if _mix < 1.0:
		_mix = minf(_mix + dt / _mix_t, 1.0); var k := _mix * _mix * (3.0 - 2.0 * _mix)
		for i in N: _now[i] = lerpf(_from[i], _p[i], k)
	else: _now = _p.duplicate()
	_said -= dt; var talks := _said > 0.0; _lips = _lips.lerp(_say if talks else Vector2(0.0, 0.5), 1.0 - exp(-26.0 * dt))
	if talks: _now[JAW] = _lips.x * 0.21; _now[SMILE] = maxf(_now[SMILE], (_lips.y - 0.35) * 0.5 * _lips.x)
	elif Mouths.busy and doing == "talk": _now[JAW] = 0.0
	else: _now[JAW] = maxf(_now[JAW], _lips.x * 0.21)
	_secondary(dt); _attend(dt); _pose()

# ------------------------------------------------ what the body does
func _arm(k: int, sf: float, sa: float, st: float, el: float, pro: float, wf := 0.0, grip := 0.35) -> void:
	var a := ARM + k * ARM_N; _p[a + SF] = sf; _p[a + SA] = sa; _p[a + ST] = st; _p[a + EL] = el; _p[a + PRO] = pro; _p[a + WF] = wf; _p[a + GRIP] = grip
func _foot(k: int, x: float, y: float, z: float, heel := 0.0, out := 0.12, knee := 0.12, toe := 0.0) -> void:
	var a := LEG + k * LEG_N; var s := _side[k].s; var h := _leg / 0.86; _p[a + FX] = x * s * h; _p[a + FY] = y * h; _p[a + FZ] = z * h; _p[a + FP] = heel; _p[a + FW] = out; _p[a + KO] = knee; _p[a + TOE] = toe
## The foot rolls over the ball (heel up) or stands on the heel (toes up): how the ankle moves.
func _roll(k: int, a: float) -> Vector3:
	var s := _side[k]; var an := s.p[13]; var ball := Vector3(an.x, 0.0, s.p[14].z + 0.012) if a > 0.0 else Vector3(an.x, 0.0, an.z + 0.045); return ball + Basis(Vector3.RIGHT, -a) * (an - ball) - an
func _n(f: float, o := 0.0) -> float: return sin(_t * f + _seed + o) * 0.6 + sin(_t * f * 0.53 + _seed * 1.7 + o * 2.0) * 0.4
func _breath(k := 1.0) -> void:
	var b := sin(_t * 1.45 + _seed); _p[SP] += b * 0.012 * k
	for q in 2: _p[ARM + q * ARM_N + CU] += b * 0.018 * k
## Hangs at the side, or keeps the held thing: a stick or spear stands on the ground beside the foot.
func _rest_hand() -> void:
	var h := _leg / 0.86
	match held:
		"stick", "spear": _arm(1, 0.62, 0.30, 0.0, 1.15, 0.15, 0.0, 1.35); _p[PLANT] = 1.0; _p[TX] = 0.36 * h; _p[TZ] = -0.27 * h; _p[SLIDE] = 1.1
		"rungu": _arm(1, 0.06, 0.12, 0.0, 0.30, 0.15, 0.0, 1.45); _p[DX] = 0.05; _p[DY] = -0.35; _p[DZ] = -0.9; _p[SLIDE] = 0.09
		"calabash": _arm(1, 0.28, 0.16, 0.5, 1.45, 0.9, 0.0, 0.8); _p[SLIDE] = 0.0
func _stand() -> void:
	var w := clampf(_n(0.31) * 2.4, -1.0, 1.0); w = w * w * w if absf(w) < 1.0 else w      # the weight rests on one leg, then on the other
	_p[PX] = 0.030 * w; _p[PY] = -0.012 - 0.008 * absf(w); _p[PR] = -0.045 * w; _p[PW] = 0.05 * _n(0.23, 1.0); _p[SR] = 0.055 * w; _p[SP] = -0.02 - _stoop * 0.6; _p[SW] = 0.05 * _n(0.27, 2.0); _p[HP] = 0.02 + _stoop * 0.5; _p[NP] = -_stoop * 0.25; _p[HW] = 0.10 * _n(0.33, 4.0); _p[HR] = 0.03 * _n(0.29, 5.0)
	_foot(0, 0.0, 0.0, 0.02 * maxf(w, 0.0) - 0.03, 0.0, 0.16, 0.14); _foot(1, 0.01, 0.0, 0.02 * maxf(-w, 0.0) + 0.02, 0.0, 0.18, 0.16)
	for k in 2: _arm(k, 0.05 + 0.03 * _n(0.41, k), 0.11 + (0.05 if _she else 0.0), 0.0, 0.24 + 0.05 * _n(0.37, k + 3.0), 0.30, 0.05, 0.38)
	if doing == "listen": _p[SP] -= 0.03; _p[NP] -= 0.06; _p[HR] += 0.07 * _n(0.4, 7.0); _p[HP] += 0.05 * maxf(sin(_t * 5.0), 0.0) * maxf(_n(0.5), 0.0); _arm(0, 0.42, 0.10, 0.95, 1.55, 0.55, 0.1, 0.5)
	_rest_hand(); _breath()
func _talk() -> void:
	_stand(); var g := smoothstep(-0.25, 0.35, _n(0.62, 1.0)); var q := smoothstep(0.0, 0.5, _n(0.47, 3.0)); var beat_ := _n(4.2); _p[HP] += 0.05 * _n(3.1); _p[HW] += 0.10 * _n(0.9); _p[HR] += 0.05 * _n(1.2, 2.0); _p[SP] -= 0.03 * g; _p[SW] += 0.05 * _n(0.8, 1.0)
	_p[JAW] = clampf(0.5 + 0.8 * sin(_t * 9.1 + _seed) * sin(_t * 5.3), 0.0, 1.0) * 0.11 * smoothstep(-0.5, 0.0, _n(1.1, 6.0))
	var a := ARM; _p[a + SF] = lerpf(_p[a + SF], 0.40 + 0.10 * beat_, g); _p[a + SA] = lerpf(_p[a + SA], 0.22, g); _p[a + ST] = lerpf(0.0, 0.30, g); _p[a + EL] = lerpf(_p[a + EL], 1.42 + 0.22 * beat_, g); _p[a + PRO] = lerpf(_p[a + PRO], -0.55 + 0.35 * _n(1.4), g); _p[a + GRIP] = lerpf(0.38, 0.22, g); _p[a + WF] = -0.18 * g
	if held == "": a = ARM + ARM_N; _p[a + SF] = lerpf(_p[a + SF], 0.34 - 0.08 * beat_, q); _p[a + SA] = lerpf(_p[a + SA], 0.20, q); _p[a + ST] = 0.25 * q; _p[a + EL] = lerpf(_p[a + EL], 1.30 - 0.18 * beat_, q); _p[a + PRO] = lerpf(_p[a + PRO], -0.45, q); _p[a + GRIP] = lerpf(0.38, 0.25, q)
## Walking and running: each foot is put down once and stays there while the body passes over it.
func _go(dt: float) -> void:
	var h := _leg / 0.86; var v := maxf(pace, 0.0) / _size; var f := v / sqrt(h); var run := smoothstep(1.9, 2.6, f); if v < 0.12: _stand(); return
	var stride := lerpf(1.22 * pow(f, 0.56), 0.92 * pow(f, 0.86) + 0.12, run) * h; var duty := lerpf(clampf(0.655 - 0.035 * f, 0.58, 0.66), clampf(0.44 - 0.035 * f, 0.24, 0.40), run); var freq := v / stride; _phase = fposmod(_phase + freq * dt, 1.0)
	var span := stride * duty; var g := _sk.global_transform; var inv := g.affine_inverse(); var air := (1.0 - duty) / freq; var k1 := clampf(f / 1.3, 0.3, 1.25)
	for k in 2:
		var s := _side[k]; var u := fposmod(_phase + 0.5 * k, 1.0); var a := LEG + k * LEG_N; var narrow := -0.028 * h - 0.012 * run * h; var plan := Vector3(narrow * s.s, 0.0, -span * 0.52); var heel: float; var at: Vector3
		if u < duty:
			var t := u / duty; var home := s.p[13] + plan + Vector3(0, 0, span * t)
			if not s.stance or s.pin == Vector3.INF: s.pin = g * home; s.stance = true
			var here := inv * s.pin; here.y = home.y
			if here.distance_to(home) > 0.30 * h: s.pin = g * home; here = home
			var strike := -0.32 * k1 * (1.0 - run); heel = strike * (1.0 - smoothstep(0.0, 0.17, t)) + smoothstep(0.48 - 0.25 * run, 1.0, t) * lerpf(0.72, 0.95, run) * minf(k1, 1.0); at = here - s.p[13] + _roll(k, heel); at.y = _roll(k, heel).y; s.off = at; _p[a + TOE] = maxf(heel, 0.0)
		else:
			s.stance = false; var t := (u - duty) / (1.0 - duty); var to := plan + _roll(k, -0.32 * k1 * (1.0 - run)); var t2 := t * t; var t3 := t2 * t; if s.pin == Vector3.INF: s.off = plan + Vector3(0, 0, span)
			at = s.off * (2.0 * t3 - 3.0 * t2 + 1.0) + to * (3.0 * t2 - 2.0 * t3); at.z += v * air * ((t3 - 2.0 * t2 + t) * 0.8 + (t3 - t2) * 0.55); at.y += h * (lerpf(0.030, 0.24, run) * sin(PI * pow(t, 0.75)) + 0.02 * sin(PI * t)); at.x += 0.012 * s.s * sin(PI * t)
			heel = lerpf(lerpf(0.72, 0.95, run) * minf(k1, 1.0), lerpf(0.05, 0.55, run), smoothstep(0.0, 0.55, t)); heel = lerpf(heel, -0.32 * k1 * (1.0 - run), smoothstep(0.45, 0.95, t)); _p[a + TOE] = maxf(heel, 0.0) * (1.0 - smoothstep(0.0, 0.3, t))
		_p[a + FX] = at.x; _p[a + FY] = at.y; _p[a + FZ] = at.z; _p[a + FP] = heel; _p[a + FW] = 0.13 * (1.0 - run); _p[a + KO] = 0.05
	var w := (_phase - duty * 0.5) * TAU; var c := cos(w); var c2 := cos(2.0 * w); var fw := cos((_phase - 0.02) * TAU)      # c: +1 when the left leg carries; fw: +1 when the left foot is in front
	_p[PY] = h * (-0.024 * k1 + 0.017 * k1 * c2) * (1.0 - run) + h * run * (-0.055 - 0.034 * c2); _p[PX] = -0.021 * c * h * (1.0 - 0.6 * run); _p[PR] = (0.055 if _she else 0.036) * c * (1.0 - 0.4 * run); _p[PW] = -0.085 * fw * k1; _p[PP] = -0.03 - 0.09 * run
	_p[SP] = -0.025 - 0.09 * run - _stoop; _p[SW] = 0.17 * fw * k1; _p[SR] = -0.05 * c; _p[NW] = -0.045 * fw * k1; _p[NP] = 0.04 + _stoop * 0.35 + 0.05 * run; _p[HP] = 0.03 + 0.012 * c2 + _stoop * 0.45 + 0.07 * run; _p[HR] = 0.012 * c
	for k in 2:
		var m := -fw if k == 0 else fw; var free := 1.0 if k == 0 or held in ["", "rungu"] else 0.35; _arm(k, 0.03 + (0.36 * k1 * m + 0.05) * free * lerpf(1.0, 1.35, run), 0.11, 0.10 * run, lerpf(0.26 + 0.17 * maxf(m, 0.0), 1.45 + 0.25 * m, run), 0.30, 0.05, lerpf(0.42, 1.0, run)); _p[ARM + k * ARM_N + CF] = 0.05 * m * free
	match held:
		"stick", "spear": # carried nearly upright, set down now and then
			if run > 0.5 or held == "spear": _arm(1, 0.10 + 0.22 * fw, 0.16, 0.0, 0.75 + 0.35 * run, 0.05, 0.0, 1.5); _p[DX] = 0.05; _p[DY] = 0.42; _p[DZ] = -0.90; _p[SLIDE] = 1.0
			else: _arm(1, 0.42 + 0.20 * fw, 0.22, 0.0, 1.10 - 0.12 * fw, 0.10, 0.0, 1.45); _p[DX] = 0.04; _p[DY] = 1.0; _p[DZ] = -0.22 * fw - 0.02; _p[SLIDE] = 1.04 + 0.05 * c2
		"rungu": _p[ARM + ARM_N + GRIP] = 1.45; _p[DX] = 0.05; _p[DY] = -0.35; _p[DZ] = -0.9; _p[SLIDE] = 0.09
		"calabash": _arm(1, 0.28 + 0.03 * fw, 0.16, 0.5, 1.45, 0.9, 0.0, 0.8)
	if doing == "herd":
		var up := smoothstep(0.35, 0.75, _n(0.55, 3.0)); if up > 0.0 and held != "": var a := ARM + ARM_N; _p[a + SF] = lerpf(_p[a + SF], 2.15 + 0.15 * _n(5.0), up); _p[a + SA] = lerpf(_p[a + SA], 0.35, up); _p[a + EL] = lerpf(_p[a + EL], 0.55, up); _p[DZ] = lerpf(_p[DZ], -0.9, up); _p[DY] = lerpf(_p[DY], 0.75, up); _p[SLIDE] = lerpf(_p[SLIDE], 0.35, up); _p[JAW] = 0.10 * up * maxf(sin(_t * 6.0), 0.0)
	_breath(0.6 + run)
## Adumu: the body a straight pole, up from the ankles, the heels never come down. A whole beat is a landing.
func _jump() -> void:
	var T := 1.0 / _rate; var con := clampf(0.27 / T, 0.2, 0.42); var f := fposmod(beat, 1.0); var top := clampf(9.8 * pow(T * (1.0 - con), 2.0) / 8.0, 0.25, 0.70) * _hop * (0.7 if _young else 1.0); var ease := smoothstep(0.0, 1.8, _since); top *= lerpf(0.35, 1.0, ease)
	var y := 0.0; var dip := 0.0; var heel: float; var push := 0.0
	if f < con: var x := f / con; dip = 0.090 * pow(sin(PI * pow(x, 0.85)), 1.3) * (1.0 - 0.25 * x); heel = lerpf(lerpf(0.66, 0.40, smoothstep(0.0, 0.45, x)), 0.98, smoothstep(0.55, 1.0, x)); push = smoothstep(0.5, 1.0, x)
	else: var x := (f - con) / (1.0 - con); y = 4.0 * top * x * (1.0 - x); heel = lerpf(lerpf(0.98, 0.80, smoothstep(0.0, 0.4, x)), 0.66, smoothstep(0.6, 1.0, x)); push = 1.0 - smoothstep(0.0, 0.25, x)
	var h := _leg / 0.86; var up := _roll(0, heel); _p[PY] = up.y + y - dip * h - 0.006; _p[PZ] = -0.055 * h; _p[PP] = 0.015; _p[SP] = 0.03 - 0.05 * dip / 0.09; _p[NP] = 0.03; _p[HP] = 0.17 + 0.05 * push - 0.9 * dip * 0.6; _p[HW] = 0.04 * _n(0.7)
	for k in 2: _foot(k, -0.022, 0.0, 0.0, heel, 0.10, 0.05, heel * (1.0 - smoothstep(0.0, 0.03, y))); _p[LEG + k * LEG_N + FY] = up.y + y; _p[LEG + k * LEG_N + FZ] = up.z + 0.025
	# the shoulders come after: they drop late on landing and shake out
	var late := f * T; var shake := exp(-late * 7.0) * cos(late * 24.0 - 0.4) * ease
	for k in 2: _arm(k, 0.02 + 0.05 * shake, 0.075 - 0.02 * push + 0.05 * absf(shake), 0.0, 0.10 + 0.14 * dip / 0.09, 0.10, 0.0, 0.55); _p[ARM + k * ARM_N + CU] = 0.10 * push - 0.17 * shake
	if held in ["stick", "spear", "rungu"]: _p[ARM + ARM_N + GRIP] = 1.45; _p[DX] = 0.02; _p[DY] = 1.0; _p[DZ] = -0.10 + 0.04 * shake; _p[SLIDE] = 0.80 if held != "rungu" else 0.09
	_p[SMILE] = _smile
## The half circle: knees give on the beat, neck and chest go forward and come back; the women let their collars bounce.
func _sway() -> void:
	var f := beat * TAU; var pulse := pow(0.5 - 0.5 * cos(f), 1.4); var slow := sin(f * 0.25 + _seed); var h := _leg / 0.86; _p[PY] = -0.014 - 0.030 * pulse * h; _p[PX] = 0.016 * slow; _p[PR] = -0.03 * slow; _p[PZ] = -0.01 * pulse; _p[PP] = -0.02 * pulse; _p[SP] = 0.05 - 0.10 * pulse - _stoop * 0.5; _p[SR] = 0.035 * slow
	_p[NP] = 0.13 - 0.36 * pulse; _p[HP] = -0.02 + 0.31 * pulse + _stoop * 0.4; _p[HW] = 0.07 * _n(0.6); _p[HR] = 0.05 * slow; _p[SMILE] = _smile; _p[JAW] = 0.09 * maxf(sin(f * 0.5 + 0.6), 0.0) * smoothstep(-0.3, 0.2, _n(0.35, 9.0))
	_foot(0, 0.0, 0.0, -0.02, 0.10 * (1.0 - pulse) * float(not _she), 0.14, 0.14); _foot(1, 0.0, 0.0, 0.02, 0.0, 0.16, 0.14); var r := _roll(0, _p[LEG + FP]); _p[LEG + FY] += r.y
	var sh := sin(f * 2.0) if _she else 0.0
	for k in 2: _arm(k, 0.05 + 0.06 * pulse, 0.12, 0.0, 0.28 + 0.12 * pulse, 0.25, 0.0, 0.45); _p[ARM + k * ARM_N + CU] = (0.10 * sh * (1.0 if k else -1.0) + 0.09 * (1.0 - pulse)) if _she else 0.05 * (1.0 - pulse); _p[ARM + k * ARM_N + CF] = 0.10 * pulse + 0.06 * sh * (1.0 if k else -1.0)
	_rest_hand()
	if held in ["stick", "spear"]: _p[PLANT] = 1.0
func _lean() -> void:
	# stands on the right leg, the left sole against the right knee, both hands high on the stick
	var h := _leg / 0.86; var w := 0.010 * _n(0.4); _p[PX] = 0.062 * h + w; _p[PY] = -0.012 * h; _p[PR] = 0.05; _p[PW] = -0.08; _p[SR] = -0.11; _p[SP] = -0.10; _p[SW] = -0.10; _p[NP] = -0.02; _p[HP] = 0.08; _p[HW] = 0.12 * _n(0.21, 4.0); _p[HR] = 0.05
	_foot(1, -0.03, 0.0, 0.0, 0.0, 0.10, 0.06); var a := LEG; var s := _side[1]; var to := Vector3(s.p[12].x - 0.030 * h - 0.055 * h, s.p[12].y - 0.03 * h, s.p[12].z + 0.030); _p[a + FX] = to.x - _side[0].p[13].x; _p[a + FY] = to.y - _side[0].p[13].y; _p[a + FZ] = to.z - _side[0].p[13].z; _p[a + FP] = 0.95; _p[a + FW] = 0.55; _p[a + KO] = 0.95
	var th := held in ["stick", "spear"]; _arm(1, 0.95, 0.10, 0.25, 1.35, 0.1, 0.0, 1.45); _arm(0, 1.05, -0.10, 0.65, 1.35, 0.1, 0.0, 1.35)
	if th: _p[PLANT] = 1.0; _p[TX] = 0.16 * h; _p[TZ] = -0.42 * h; _p[SLIDE] = 1.2; var b := ARM; _p[b + IK] = 1.0; b = ARM + ARM_N; _p[b + IK] = 1.0; _p[b + IX] = 0.13 * h; _p[b + IY] = 1.26 * h; _p[b + IZ] = -0.30 * h
	else: _arm(1, 0.05, 0.12, 0.0, 0.25, 0.3); _arm(0, 0.05, 0.12, 0.0, 0.25, 0.3); _foot(0, 0.02, 0.0, -0.05)
	_breath()
func _sit() -> void:
	var h := _leg / 0.86; var low := _she or _young; var y := _rest[0].y; _p[PY] = (0.125 if low else 0.33) * h - y; _p[SP] = -0.16 - _stoop * 0.5 + 0.02 * _n(0.3); _p[PP] = 0.10; _p[SW] = 0.06 * _n(0.25); _p[NP] = -0.05; _p[HP] = 0.10 + _stoop * 0.4; _p[HW] = 0.16 * _n(0.3, 4.0); _p[HR] = 0.03 * _n(0.3)
	if low: # on the ground, legs straight out in front, hands in the lap
		_foot(0, 0.0, 0.055, -0.80, -0.75, 0.15, 0.10); _foot(1, -0.03, 0.055, -0.82, -0.70, 0.2, 0.10)
		for k in 2: _arm(k, 0.50 + 0.04 * _n(1.3, k), 0.06, 0.55, 0.95 + 0.07 * _n(1.7, k), 0.75, 0.1, 0.55)
	else: # on a low stool
		_foot(0, 0.06, 0.0, -0.40, 0.0, 0.25, 0.30); _foot(1, 0.06, 0.0, -0.34, 0.0, 0.25, 0.30)
		for k in 2: _arm(k, 0.55, 0.10, 0.25, 0.85 + 0.03 * _n(0.5, k), 0.9, 0.15, 0.4)
	if held in ["stick", "spear"]: _arm(1, 0.72, 0.22, 0.0, 1.05, 0.1, 0.0, 1.4); _p[PLANT] = 1.0; _p[TX] = 0.34 * h; _p[TZ] = -0.42 * h; _p[SLIDE] = 0.9
	elif held != "": _rest_hand()
	_breath()
func _squat() -> void:
	var h := _leg / 0.86; _p[PY] = 0.25 * h - _rest[0].y; _p[PZ] = 0.10 * h; _p[PP] = -0.22; _p[SP] = -0.38; _p[NP] = 0.14; _p[HP] = 0.20; _p[HW] = 0.12 * _n(0.4); _p[SW] = 0.05 * _n(0.7)
	for k in 2: _foot(k, 0.045, 0.0, -0.04 - 0.05 * k, 0.0, 0.42, 0.42); _arm(k, 0.95 + 0.07 * _n(1.5, k), 0.04, 0.20, 0.42 + 0.12 * _n(1.9, k + 2.0), 0.6, 0.0, 0.6)
	if held in ["stick", "spear"]: _arm(1, 1.35, 0.15, 0.0, 0.75, 0.1, 0.0, 1.4); _p[PLANT] = 1.0; _p[TX] = 0.26 * h; _p[TZ] = -0.55 * h
	_breath()
func _shout() -> void:
	var a := smoothstep(0.0, 0.22, _since); var s := sin(_t * 7.5); var step := smoothstep(0.2, 0.9, _n(0.8)); _p[PY] = -0.045; _p[PZ] = -0.04 - 0.05 * step; _p[PW] = 0.18; _p[PP] = -0.05; _p[SP] = 0.02 - 0.07 * s * 0.5; _p[SW] = -0.12 + 0.08 * s; _p[NP] = -0.10; _p[HP] = 0.12; _p[JAW] = (0.24 + 0.08 * sin(_t * 11.0)) * a * smoothstep(-0.35, -0.1, _n(1.3))
	_foot(0, 0.02, 0.0, -0.20 - 0.05 * step, 0.0, 0.05, 0.12); _foot(1, 0.05, 0.0, 0.17, 0.22, 0.35, 0.12, 0.22); _p[LEG + LEG_N + FY] = _roll(1, 0.22).y
	_arm(1, 2.55 + 0.22 * s, 0.32, 0.0, 0.50 - 0.25 * s, 0.1, 0.0, 1.5 if held != "" else 0.9); _p[ARM + ARM_N + CU] = 0.22; _arm(0, 1.15 + 0.22 * sin(_t * 7.5 + 1.0), 0.55, 0.0, 0.65, 0.4, 0.0, 0.15); _p[DX] = 0.05; _p[DY] = 0.55 + 0.35 * s; _p[DZ] = -0.85; _p[SLIDE] = 1.0 if held in ["stick", "spear"] else 0.09
	if held == "calabash": _p[SLIDE] = 0.0; _rest_hand()
func _throw() -> void:
	# draws back over the right foot, steps into the left, hip before chest before arm, and follows through
	var t := _since; var back := smoothstep(0.0, 0.34, t) * (1.0 - smoothstep(0.42, 0.62, t)); var hip := smoothstep(0.36, 0.56, t); var chest := smoothstep(0.42, 0.62, t); var arm := smoothstep(0.48, 0.66, t); var after := smoothstep(0.62, 0.95, t); var end := smoothstep(1.15, 1.9, t); var h := _leg / 0.86
	var q := PackedFloat32Array(); if end > 0.0: _stand(); q = _p.duplicate(); _p.fill(0.0)
	_p[PZ] = (0.13 * back - 0.20 * hip - 0.06 * after) * h; _p[PY] = -0.055 - 0.05 * back - 0.03 * after; _p[PW] = -0.95 * back - 0.35 * (1.0 - hip) * smoothstep(0.0, 0.3, t) + 0.30 * hip; _p[PP] = -0.05 - 0.10 * after; _p[SW] = -0.35 * back + 0.35 * chest; _p[SP] = 0.13 * back - 0.16 * chest - 0.20 * after; _p[SR] = 0.10 * back - 0.08 * chest; _p[NW] = -(_p[PW] + _p[SW]) * 0.45; _p[HW] = -(_p[PW] + _p[SW]) * 0.45; _p[HP] = 0.05 + 0.12 * after
	var lift := smoothstep(0.14, 0.32, t) * (1.0 - smoothstep(0.40, 0.52, t)); _foot(0, 0.0, 0.10 * lift, lerpf(-0.04, -0.42, smoothstep(0.18, 0.50, t)), -0.2 * lift, 0.05, 0.08); var drag := smoothstep(0.66, 1.05, t); var heel := 0.75 * smoothstep(0.45, 0.68, t); _foot(1, 0.03, 0.0, lerpf(0.26, 0.10, drag), heel, 0.55 - 0.4 * hip, 0.12, heel); _p[LEG + LEG_N + FY] += _roll(1, heel).y
	_arm(1, lerpf(lerpf(0.6, 1.55, smoothstep(0.0, 0.3, t)), 2.75, arm) - 2.1 * after, lerpf(1.05 * smoothstep(0.0, 0.3, t), 0.15, arm), 0.0, lerpf(1.55, 0.16, arm) + 0.35 * after, 0.2 + 0.5 * after, 0.0, 1.5 - 1.2 * after); _p[ARM + ARM_N + CU] = 0.20 * (back + arm) * (1.0 - after); _arm(0, 1.45 * back + 0.5 * (1.0 - after) * chest - 0.25 * after, 0.35, 0.0, 0.35 + 0.7 * after, 0.4, 0.0, 0.2); _p[SLIDE] = 1.05; _p[DY] = 0.13; _p[DZ] = -1.0; _p[DX] = 0.0; _p[JAW] = 0.12 * chest * (1.0 - after)
	if end > 0.0: for i in N: _p[i] = lerpf(_p[i], q[i], end)
func _let_go() -> void:
	_sent = true; if held != "spear": return
	var g := _prop.global_transform; var d := g.basis.y.normalized(); _prop.visible = false; released.emit(Transform3D(Basis.looking_at(d, Vector3.UP), _sk.global_transform * _side[1].hand.origin))
func _point() -> void:
	_stand(); var k := 0 if held != "" else 1; _arm(k, 1.42 + 0.03 * _n(1.2), 0.10, 0.0, 0.10, 0.75, 0.0, 0.0); _p[ARM + k * ARM_N + GRIP] = -1.0; _p[ARM + k * ARM_N + CU] = 0.10; _p[SW] += 0.12 * (1.0 if k else -1.0)
func _wave() -> void:
	_stand(); var k := 0 if held != "" else 1; _arm(k, 2.35, 0.45, 0.0, 0.70, 0.9, 0.0, 0.08); _p[ARM + k * ARM_N + ST] = 0.35 * sin(_t * 6.5); _p[ARM + k * ARM_N + WD] = 0.15 * sin(_t * 6.5 - 0.6); _p[ARM + k * ARM_N + CU] = 0.18; _p[SMILE] = 0.7

# ------------------------------------------------ what follows by itself: cloth, plaits, eyes
func _secondary(dt: float) -> void:
	var g := _sk.global_transform; var at := g * Vector3(_now[PX], _now[PY] + 1.0, _now[PZ])
	if _was == Vector3.INF or at.distance_to(_was) > 1.0: _was = at; _was_v = Vector3.ZERO
	var v := (at - _was) / maxf(dt, 0.001); var acc := g.basis.inverse() * ((v - _was_v) / maxf(dt, 0.001)); acc = acc.limit_length(30.0); _was = at; _was_v = v; var air := g.basis.inverse() * v
	var st := minf(dt, 0.03); _cloth_v += (-_cloth * 95.0 - _cloth_v * 8.0 - acc * 0.42 - Vector3(air.x, 0, air.z) * 2.0) * st; _cloth = (_cloth + _cloth_v * st).limit_length(0.13); _braid_v += (-_braid * 110.0 - _braid_v * 5.0 - acc * 6.0) * st; _braid = (_braid + _braid_v * st).limit_length(0.95)
func _attend(dt: float) -> void:
	var to := Vector2.ZERO; var seen := false
	if _look != Vector3.INF:
		var d := _sk.global_transform.affine_inverse() * _look - Vector3(_now[PX], _rest[4].y + 0.05 + _now[PY], _now[PZ]); var yaw := atan2(-d.x, -d.z) - (_now[PW] + _now[SW]); yaw = wrapf(yaw, -PI, PI); seen = absf(yaw) < 2.2; to = Vector2(clampf(yaw, -1.25, 1.25), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.8, 0.6)) if seen else Vector2.ZERO
	_next_glance -= dt
	if _next_glance < 0.0: _next_glance = randf_range(0.6, 3.5); _glance = Vector2(randfn(0.0, 0.16), randfn(-0.02, 0.05)) if not seen else Vector2(randfn(0.0, 0.03), randfn(0.0, 0.02))
	_gaze = _gaze.lerp(to, 1.0 - exp(-dt * 4.5)); var rest := (to - _gaze) if seen else Vector2.ZERO; _eyes = _eyes.lerp((rest + _glance).clamp(Vector2(-0.5, -0.32), Vector2(0.5, 0.28)), 1.0 - exp(-dt * 28.0)); _next_blink -= dt
	if _next_blink < 0.0: _next_blink = randf_range(1.6, 5.5); _blink = 1.0
	if _blink > 0.0: _blink = maxf(_blink - dt / 0.17, 0.0)
	var lid := sin(PI * minf(_blink * 1.0, 1.0)); lid = maxf(lid, clampf(0.24 - _eyes.y * 0.8, 0.12, 0.5)); lid = maxf(lid, _smile * 0.25 * _now[SMILE])
	if absf(lid - (_skin.get("blend_shapes/blink") as float)) > 0.01: _skin.set("blend_shapes/blink", lid)
	var sm: float = _now[SMILE]; if absf(sm - (_skin.get("blend_shapes/smile") as float)) > 0.02: _skin.set("blend_shapes/smile", sm)

# ------------------------------------------------ bones
static func _e(p: float, y: float, r: float) -> Basis: return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, p) * Basis(Vector3.BACK, r)
## Axes along a limb (y against its direction) with the bend towards pole.
static func _frame(d: Vector3, pole: Vector3) -> Basis: var y := -d; var x := pole.cross(y).normalized(); return Basis(x, y, x.cross(y))
func _turn(i: int, b: Basis) -> void: _sk.set_bone_pose_rotation(i, b.get_rotation_quaternion())
func _pose() -> void:
	var p := _now; var low := 0.0
	if _world: # uneven ground: each foot finds its own height, the hips go down with the lower one
		var g := _sk.global_transform
		for s in _side: var w := g * (s.p[13] + Vector3(p[LEG + (FX if s.s < 0 else LEG_N + FX)], 0, p[LEG + (FZ if s.s < 0 else LEG_N + FZ)])); s.ground = lerpf(s.ground, clampf((_world.ground(w.x, w.z) - g.origin.y) / _size, -0.35, 0.35), 0.35); low = minf(low, s.ground)
	_drop = low
	var bp := _e(p[PP], p[PW], p[PR]); var at := _rest[0] + Vector3(p[PX], p[PY] + low, p[PZ]); _legs(p, bp, at)
	at.y -= _give; for s in _side: s.knee.y += 0.0
	_sk.set_bone_pose_position(0, at); _turn(0, bp); var ls := _e(p[SP] * 0.5, p[SW] * 0.4, p[SR] * 0.5); var bs := bp * ls; _turn(1, ls); var lc := _e(p[SP] * 0.5, p[SW] * 0.6, p[SR] * 0.5); var bc := bs * lc; _turn(2, lc)
	var chest := at + bp * (_rest[1] - _rest[0]) + bs * (_rest[2] - _rest[1]); var gy := _gaze.x; var gp := _gaze.y - p[HP] * 0.5 * float(_gaze.length() > 0.05)
	var ln := _e(p[NP] + gp * 0.35, p[NW] + gy * 0.42, p[NR]); var lh := _e(p[HP] + gp * 0.5, p[HW] + gy * 0.42, p[HR]); _turn(3, ln); _turn(4, lh); _turn(5, Basis(Vector3.RIGHT, 0.035 - p[JAW])); var eye := _e(_eyes.y, _eyes.x, 0.0); _turn(6, eye); _turn(7, eye)
	var hang := (bc * ln * lh).inverse() * Basis(Vector3.RIGHT, 0.0); var bend := _e(-_braid.z - 0.1, 0.0, _braid.x).slerp(Basis(), 0.25); var free := Basis().slerp(hang.orthonormalized(), 0.55); _turn(8, free * bend.slerp(Basis(), 0.45)); _turn(9, bend)
	if who == "moran": _sk.set_bone_pose_scale(9, Vector3(1.0 + 0.25 * absf(_braid.y), 1.0 - 0.22 * clampf(_braid.y, 0.0, 1.0), 1.0))
	_shaft(p, bc, chest); _show(bp)
var _give := 0.0
func _legs(p: PackedFloat32Array, bp: Basis, at: Vector3) -> void:
	_give = 0.0; var hips: Array[Vector3] = []; var ends: Array[Vector3] = []
	for k in 2: # if a leg cannot reach its foot the hips sink
		var s := _side[k]; var a := LEG + k * LEG_N; var hip := at + bp * (s.p[11] - _rest[0]); var end := s.p[13] + Vector3(p[a + FX], p[a + FY] + s.ground, p[a + FZ]); hips.append(hip); ends.append(end); var d := end - hip; var far := (s.l1 + s.l2) * 0.9985; var flat := Vector2(d.x, d.z).length()
		if d.length() > far and flat < far: _give = maxf(_give, -d.y - sqrt(far * far - flat * flat))
	_give = minf(_give, 0.12)
	for k in 2:
		var s := _side[k]; var a := LEG + k * LEG_N; var hip := hips[k] - Vector3(0, _give, 0); var d := ends[k] - hip; var l := clampf(d.length(), 0.12, (s.l1 + s.l2) * 0.9995); var dir := d.normalized(); var out := p[a + KO] + p[a + FW] * 0.4; var pole := bp * Vector3(sin(out) * s.s, 0.0, -cos(out)); pole.y += maxf(0.0, -dir.z) * 0.9; pole = (pole - dir * pole.dot(dir)).normalized()
		var c := (s.l1 * s.l1 + l * l - s.l2 * s.l2) / (2.0 * l); var knee := hip + dir * c + pole * sqrt(maxf(s.l1 * s.l1 - c * c, 0.0)); var end := hip + dir * l; var d1 := (knee - hip).normalized(); var d2 := (end - knee).normalized()
		var b1 := _frame(d1, pole - d1 * pole.dot(d1)) * s.t1; var b2 := _frame(d2, pole - d2 * pole.dot(d2)) * s.t2; var bf := Basis(Vector3.UP, -p[a + FW] * s.s + p[PW] * 0.35) * Basis(Vector3.RIGHT, -p[a + FP]); s.knee = knee; s.ankle = end
		_turn(s.b[11], bp.transposed() * b1); _turn(s.b[12], b1.transposed() * b2); _turn(s.b[13], b2.transposed() * bf); _turn(s.b[14], Basis(Vector3.RIGHT, p[a + TOE] * 0.9))
func _shaft(p: PackedFloat32Array, bc: Basis, chest: Vector3) -> void:
	var dir := Vector3(p[DX], p[DY], p[DZ]).normalized(); var tip := Vector3(p[TX], _side[1].ground, p[TZ]); var slide := p[SLIDE]; var pl := p[PLANT] if held in ["stick", "spear"] else 0.0
	for k: int in [1, 0]:
		var s := _side[k]; var a := ARM + k * ARM_N; var bk := bc * _e(0.0, p[a + CF] * s.s, p[a + CU] * s.s); var sh := chest + bc * (s.p[0] - _rest[2]) + bk * (s.p[1] - s.p[0]); _turn(s.b[0], bc.transposed() * bk); var uf := bc * Basis(Vector3.RIGHT, p[a + SF]) * Basis(Vector3.BACK, s.s * p[a + SA]) * Basis(Vector3.UP, s.s * p[a + ST]); var ff := uf * Basis(Vector3.RIGHT, p[a + EL])
		if p[a + IK] > 0.01 and held in ["stick", "spear"]: # the hand goes to a place: high on the stick, the left one just under the right one
			var to := Vector3(p[a + IX], p[a + IY], p[a + IZ]) if k == 1 else _side[1].hand.origin - dir * 0.105 * _leg / 0.86; var qh := Basis(s.qh); to -= (ff * qh) * (s.grip - s.p[4]) * 0.8; var d := to - sh; var l := clampf(d.length(), 0.1, (s.a1 + s.a2) * 0.998); var n := d.normalized(); var pole := (bc * Vector3(0.75 * s.s, -0.65, 0.35)); pole = (pole - n * pole.dot(n)).normalized(); var c := (s.a1 * s.a1 + l * l - s.a2 * s.a2) / (2.0 * l); var el := sh + n * c + pole * sqrt(maxf(s.a1 * s.a1 - c * c, 0.0)); var w := sh + n * l
			var iu := _frame((el - sh).normalized(), -pole); var i_f := _frame((w - el).normalized(), -pole); uf = uf.slerp(iu.orthonormalized(), p[a + IK]); ff = ff.slerp(i_f.orthonormalized(), p[a + IK])
		var bu := uf * Basis(s.qu); var pro := s.s * p[a + PRO]; var qf := Basis(s.qf); var b1 := ff * Basis(Vector3.UP, pro * 0.3) * qf; var b2 := ff * Basis(Vector3.UP, pro * 0.7) * qf; var bh := ff * Basis(Vector3.UP, pro) * Basis(Vector3.BACK, -s.s * p[a + WF]) * Basis(Vector3.RIGHT, p[a + WD]) * Basis(s.qh)
		var el2 := sh + bu * (s.p[2] - s.p[1]); var wr := el2 + b1 * (s.p[4] - s.p[2]); var grips := held in ["stick", "spear", "rungu"] and (k == 1 or p[a + IK] > 0.5)
		if grips:
			var hold_at := wr + bh * (s.grip - s.p[4]); if k == 1: dir = dir.slerp((hold_at - tip).normalized(), pl).normalized() if pl > 0.001 else dir
			var u := bh * s.u; if u.dot(dir) < 0.0: u = -u
			var an := u.angle_to(dir); if an > 0.01: bh = Basis(u.cross(dir).normalized(), minf(an, 1.15)) * bh
		s.hand = Transform3D(bh, wr + bh * (s.grip - s.p[4])); _turn(s.b[1], bk.transposed() * bu); _turn(s.b[2], bu.transposed() * b1); _turn(s.b[3], b1.transposed() * b2); _turn(s.b[4], b1.transposed() * bh)
		var g: float = p[a + GRIP]; var one := g < -0.5; var c1 := 1.35 if one else g; _turn(s.b[9], Basis(s.curl, c1 * 0.95)); _turn(s.b[10], Basis(s.curl, c1 * 1.15)); var ix := 0.02 if one else maxf(g - 0.06, 0.0); _turn(s.b[7], Basis(s.curl, ix * 0.95)); _turn(s.b[8], Basis(s.curl, ix * 1.1)); _turn(s.b[5], Basis(s.thumb, clampf(c1, 0.0, 1.5) * 0.40)); _turn(s.b[6], Basis(s.curl, clampf(c1, 0.0, 1.5) * 0.35))
	if not _prop.visible: return
	var h := _side[1].hand
	if held == "calabash": _prop.transform = Transform3D(Basis(Quaternion(Vector3.UP, (Vector3.UP + bc.y * 0.4 + Vector3(0.15, 0, 0)).normalized())), h.origin + h.basis * _side[1].palm * 0.055); return
	if pl > 0.0: slide = lerpf(slide, (h.origin - tip).length(), pl)
	_prop.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), h.origin - dir * slide)
func _show(bp: Basis) -> void:
	var q := bp.get_rotation_quaternion(); var a := _side[0]; var b := _side[1]; var at := _rest[0] + Vector3(_now[PX], _now[PY] + _drop - _give, _now[PZ]); var ha := at + bp * (a.p[11] - _rest[0]); var hb := at + bp * (b.p[11] - _rest[0]); var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var near := cam == null or cam.global_position.distance_to(global_position) < 63.0
	var m := _wear if near else _light
	m.set_instance_shader_parameter("turn", Vector4(q.x, q.y, q.z, q.w)); m.set_instance_shader_parameter("hip_l", Vector4(ha.x, ha.y, ha.z, 1)); m.set_instance_shader_parameter("hip_r", Vector4(hb.x, hb.y, hb.z, 1)); m.set_instance_shader_parameter("knee_l", Vector4(a.knee.x, a.knee.y, a.knee.z, 0)); m.set_instance_shader_parameter("knee_r", Vector4(b.knee.x, b.knee.y, b.knee.z, 0))
	m.set_instance_shader_parameter("foot_l", Vector4(a.ankle.x, a.ankle.y, a.ankle.z, 0)); m.set_instance_shader_parameter("foot_r", Vector4(b.ankle.x, b.ankle.y, b.ankle.z, 0)); m.set_instance_shader_parameter("swing", Vector4(_cloth.x, _cloth.y, _cloth.z, 0.25))

# ------------------------------------------------ things in the hand; the lower end is the origin, +Y along the shaft
static func _thing(nm: String) -> Mesh:
	if _things.has(nm): return _things[nm]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var wood := Color(0.16, 0.085, 0.040, 0.0); var iron := Color(0.36, 0.36, 0.37, 1.0)
	match nm:
		"stick": _lathe(st, [[0.0, 0.007], [0.02, 0.010], [0.5, 0.0115], [1.1, 0.0125], [1.62, 0.013], [1.66, 0.016], [1.69, 0.012], [1.70, 0.0]], 7, wood, 0.012)
		"rungu": _lathe(st, [[0.0, 0.0], [0.004, 0.012], [0.03, 0.013], [0.30, 0.011], [0.40, 0.013], [0.435, 0.026], [0.465, 0.036], [0.495, 0.034], [0.518, 0.020], [0.524, 0.0]], 9, wood * Color(0.6, 0.55, 0.5, 1.0), 0.0)
		"spear": # an iron spike, a short grip of wood, a long narrow blade
			_lathe(st, [[0.0, 0.0], [0.04, 0.005], [0.70, 0.009]], 6, iron, 0.0); _lathe(st, [[0.70, 0.012], [0.72, 0.014], [1.18, 0.014], [1.20, 0.012]], 7, wood, 0.0); _lathe(st, [[1.20, 0.010], [1.32, 0.008]], 6, iron, 0.0); var w := [[1.32, 0.008], [1.40, 0.019], [1.70, 0.022], [1.98, 0.020], [2.10, 0.012], [2.16, 0.0]]
			for i in w.size() - 1:
				for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
					var a0 := Vector3(w[i][1] * q.x, w[i][0], 0); var a1 := Vector3(w[i + 1][1] * q.x, w[i + 1][0], 0); var c0 := Vector3(0, w[i][0], 0.005 * q.y); var c1 := Vector3(0, w[i + 1][0], 0.005 * q.y if i < w.size() - 2 else 0.0); var n := Vector3(q.x * 0.22, 0, q.y).normalized(); var t := [a0, a1, c0, a1, c1, c0] if q.x * q.y > 0 else [a0, c0, a1, a1, c0, c1]
					for v: Vector3 in t: st.set_color(iron * Color(1.35, 1.35, 1.35, 1.0)); st.set_normal(n); st.add_vertex(v)
		_: _lathe(st, [[-0.13, 0.0], [-0.125, 0.035], [-0.09, 0.066], [-0.03, 0.078], [0.03, 0.066], [0.08, 0.042], [0.14, 0.028], [0.19, 0.027], [0.195, 0.031], [0.215, 0.031], [0.22, 0.0]], 14, Color(0.17, 0.075, 0.030, 0.0), 0.0); _lathe(st, [[0.075, 0.046], [0.085, 0.048], [0.10, 0.040]], 14, Color(0.6, 0.55, 0.45, 0.0), 0.0); _lathe(st, [[0.10, 0.040], [0.112, 0.036]], 14, Color(0.45, 0.02, 0.02, 0.0), 0.0)
	var m := st.commit(); var mat := ShaderMaterial.new(); mat.shader = load("res://people/thing.gdshader"); m.surface_set_material(0, mat); _things[nm] = m; return m
static func _lathe(st: SurfaceTool, r: Array, sides: int, c: Color, crook: float) -> void:
	for i in r.size() - 1:
		var y0: float = r[i][0]; var y1: float = r[i + 1][0]; var a: float = r[i][1]; var b: float = r[i + 1][1]; var up := (a - b) / maxf(y1 - y0, 0.001); var o0 := Vector3(sin(y0 * 4.1), 0, sin(y0 * 6.3 + 1.0)) * crook; var o1 := Vector3(sin(y1 * 4.1), 0, sin(y1 * 6.3 + 1.0)) * crook
		for k in sides:
			var u := Vector2.from_angle(TAU * k / sides); var v := Vector2.from_angle(TAU * (k + 1) / sides); var q := [Vector3(u.x * a, y0, u.y * a) + o0, Vector3(u.x * b, y1, u.y * b) + o1, Vector3(v.x * b, y1, v.y * b) + o1, Vector3(v.x * a, y0, v.y * a) + o0]; var n := [Vector3(u.x, up, u.y).normalized(), Vector3(u.x, up, u.y).normalized(), Vector3(v.x, up, v.y).normalized(), Vector3(v.x, up, v.y).normalized()]
			for j: int in [0, 2, 1, 0, 3, 2]: st.set_color(c); st.set_normal(n[j]); st.add_vertex(q[j])
