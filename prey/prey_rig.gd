class_name PreyRig
extends Node3D
## Procedural animator for hoofed animals. Same idea as LionRig: footfall patterns, world-pinned hooves, IK legs.
## Straight pillar legs that fold at knee and hock, a stiff back, a grazing neck, and a fall onto the side.
class Hoof:
	var side := 1.0; var fore := false; var swing := false; var t := 0.0; var pos := Vector3.ZERO; var from := Vector3.ZERO; var yaw := 0.0; var from_yaw := 0.0
	var tilt := 0.0; var curl := 0.0; var slide := 0.0; var b: Array[int] = []; var l1 := 0.0; var l2 := 0.0; var l3 := 0.0; var home := Vector3.ZERO; var meta := Vector3.ZERO; var parent := 0; var dead_y := 0.0; var lay := Vector3.UP; var normal := Vector3.UP; var seen := 1.0; var bump := 0.0; var over := 0.0
const LEGS: Array[String] = ["LH", "LF", "RH", "RF"]
const SPEED: Array[float] = [0.0, 0.6, 1.3, 2.6, 5.0, 9.0, 14.5, 32.0]
const STRIDE: Array[float] = [0.8, 1.05, 1.5, 2.1, 3.0, 4.3, 5.8, 10.8]
const DUTY: Array[float] = [0.75, 0.70, 0.63, 0.46, 0.33, 0.225, 0.165, 0.12]
const WALK: Array[float] = [0.0, 0.23, 0.50, 0.73]
const TROT: Array[float] = [0.0, 0.50, 0.50, 1.00]
const GALLOP: Array[float] = [0.0, 0.40, 0.11, 0.53]     # transverse gallop, one gathered airborne moment
const SPECIES := {wildebeest = [0.27, 1.25, 1.35], buffalo = [0.42, 1.52, 1.30], zebra = [0.27, 1.33, 0.0], impala = [0.17, 0.88, 0.0], warthog = [0.17, 0.70, 0.0], hyena = [0.17, 0.86, 0.0], elephant = [0.66, 2.62, 1.0], giraffe = [0.34, 2.90, 1.0], rhino = [0.46, 1.52, 0.0], leopard = [0.13, 0.66, 1.0], cheetah = [0.115, 0.84, 1.0], cattle = [0.285, 1.28, 0.0]}      # half width, back height, neck stretch when grazing (0 = work it out)
signal hoof_landed(pos: Vector3, strength: float)
## What sets a species apart. size: leg length against a wildebeest; g: how neck, throat, head and back bend to feed; step: length of stride;
## amble: never leaves the walk, however fast (elephants cannot gallop); walk / gallop: footfalls; trot: 0 skips it; bend: how much the back works in a gallop; nod: how far the neck swings
const TRAIT := {
	elephant = {size = 1.78, g = Vector4(0.04, 0.05, 0.10, 0.0), amble = true, step = 0.80, bend = 0.0, fold = 0.62},
	giraffe = {size = 2.06, g = Vector4(0.42, 0.26, -0.16, 0.0), walk = [0.0, 0.16, 0.50, 0.66], gallop = [0.0, 0.66, 0.14, 0.46], trot = 0.0, step = 0.66, bend = 0.45, nod = 1.9, fold = 0.8},
	cattle = {bend = 0.7, step = 0.95, nod = 1.3},
	rhino = {bend = 0.55, fold = 0.75, step = 0.92},
	leopard = {size = 0.51, g = Vector4(0.75, 0.85, 0.35, 0.0), gallop = [0.0, 0.62, 0.12, 0.50], bend = 1.8, cat = true, rise = 0.022, reach = Vector2(0.055, 0.03)},
	cheetah = {gallop = [0.0, 0.63, 0.12, 0.52], bend = 3.2, cat = true, step = 1.05, size = 0.72, g = Vector4(0.8, 0.9, 0.35, 0.0), rise = 0.035, reach = Vector2(0.10, 0.05)}}
var _amble := false; var _walk_t: Array = WALK; var _gallop_t: Array = GALLOP; var _trots := 1.0; var _step := 1.0; var _bend := 1.0; var _nod := 1.0; var _fold := 1.0; var _cat := false; var _rise := 0.0; var _reach := Vector2.ZERO; var _tails := 3; var _trunks := 0
var lie := 0.0                                           # cats: 0 up .. 1 lying on the belly
var perch := false                                       # on a branch: the tail hangs down
var trunk_up := 0.0                                      # elephants: 0 hanging .. 1 raised to trumpet
var _tu := 0.0; var _bite_t := randf() * 9.0; var _lay := 0.0
var species := "wildebeest"
# the artist's movements for neck, head, jaw, ears, trunk and tail; legs and body stay with the ground
var _clips := {}; var _slot := {}; var _turn: Array[Quaternion] = []; var _own := 0.0; var _laps := randi() % 2; var _far := false
var strike := -1.0                                       # elephants: seconds into a blow with the tusks, below zero when not
var ground: Callable                                     # (x, z) -> height
var speed := 0.0
var yaw_rate := 0.0
var graze := 0.0
var alert := 0.0
var look_at_point := Vector3.INF
var struggle := 0.0
var fall := 0.0                                          # 0 standing .. 1 lying on its side
var rush := 0.0                                          # 0..1 how fast it was going when it went down
const HIT := 0.66                                        # the moment in a fall when the ribs meet the ground
var _kn := 0.0; var _hk := 0.0; var _ro := 0.0; var _jolt := 0.0      # front knees gone, hind legs gone, rolled over, shock after the hit
## A fall in stages: the front knees fold, the hind legs give, the weight topples faster and faster, hits, and rocks to rest.
func _stages() -> void:
	var q := fall; _kn = smoothstep(0.0, 0.30, q); _hk = smoothstep(lerpf(0.13, 0.20, rush), 0.46, q); var u := clampf((q - 0.20) / (HIT - 0.20), 0.0, 1.0); _ro = pow(u, 2.3); _jolt = 0.0
	if q > HIT: var w := (q - HIT) / (1.0 - HIT); _jolt = absf(sin(w * PI * 2.5)) * pow(1.0 - w, 2.6); _ro = 1.0 - 0.085 * _jolt
var haul := 0.0; var haul_side := 1.0; var _haul := 0.0      # a lion hangs on the rump: the hindquarters are dragged down, to its right with +1
var thrash := 0.0                                        # down but alive: the legs kick
var fall_dir := 1.0                                      # +1 falls to its right
var phase := randf()
var skel: Skeleton3D
var id := {}
var rest: Array[Vector3] = []
var pos: Array[Vector3] = []
var _tips: Array[Vector3] = []
var _parent: Array[int] = []
var _bas: Array[Basis] = []
var hooves: Array[Hoof] = []
var _time := randf() * 100.0
var _last := Vector3.INF
var _look := Vector2.ZERO
var _h := Vector2.INF
var _curve := 0.0
var _graze := 0.0
var _alert := 0.0
var _F := Transform3D()
var _stretch := 1.35
var size := 1.0                                          # leg length compared with a wildebeest: small animals take shorter, quicker steps
var air := -1.0                                          # 0..1 through a leap
var _g := Vector4(1.02, 1.38, 0.80, 0.05)                 # how far neck, throat and head bend down to graze, and the bow of the back
var _tup := 0.0
var _slope := 0.0                                        # hill along the body, + nose up
var _cross := 0.0                                        # hill across it, + right side higher
var _sink := 0.0                                         # crouch, so that every planted hoof can reach the ground
var _over := 0.0
var half_width := 0.27
var bite := Vector3.INF                                    # world point where jaws hold the neck of a carcass
var lifted := 0.0                                        # how high the shoulders are carried off the ground
var _lie := Basis()                                      # lies along the slope
var back_height := 1.25

func _ready() -> void:
	skel = load("res://prey/%s.scn" % species).instantiate(); add_child(skel)
	half_width = SPECIES[species][0]; back_height = SPECIES[species][1]; _stretch = SPECIES[species][2]
	for i in skel.get_bone_count():
		id[skel.get_bone_name(i)] = i; _parent.append(skel.get_bone_parent(i)); rest.append(skel.get_bone_global_rest(i).origin); _tips.append(skel.get_bone_meta(i, "tail")); pos.append(rest[i]); _bas.append(Basis())
	for i in 4:
		var s := LEGS[i][0]; var f := Hoof.new(); f.fore = LEGS[i][1] == "F"; f.side = 1.0 if s == "R" else -1.0
		for n in (["humerus_", "forearm_", "hand_", "ftoes_"] if f.fore else ["femur_", "tibia_", "foot_", "htoes_"]): f.b.append(id[n + s])
		f.parent = id.chest if f.fore else id.pelvis
		f.l1 = rest[f.b[0]].distance_to(rest[f.b[1]]); f.l2 = rest[f.b[1]].distance_to(rest[f.b[2]]); f.l3 = rest[f.b[2]].distance_to(rest[f.b[3]]); f.home = rest[f.b[3]]; f.meta = rest[f.b[2]] - rest[f.b[3]]; hooves.append(f)
	var tr: Dictionary = TRAIT.get(species, {}); _amble = tr.get("amble", false); _walk_t = tr.get("walk", WALK); _gallop_t = tr.get("gallop", GALLOP); _trots = tr.get("trot", 1.0); _step = tr.get("step", 1.0); _bend = tr.get("bend", 1.0); _nod = tr.get("nod", 1.0); _fold = tr.get("fold", 1.0); _cat = tr.get("cat", false); _rise = tr.get("rise", 0.0); _reach = tr.get("reach", Vector2.ZERO)
	if species == "leopard": Eyeshine.on(skel, Vector3(0.0584, 0.6866, -0.792), 0.0115)
	elif species == "cheetah": Eyeshine.on(skel, Vector3(0.052, 0.960, -0.864), 0.0105)
	while id.has("tail%d" % (_tails + 1)): _tails += 1
	while id.has("trunk%d" % (_trunks + 1)): _trunks += 1
	if skel.has_meta("clips"):
		_clips = skel.get_meta("clips"); var mv: PackedStringArray = skel.get_meta("move"); _turn.resize(mv.size())
		for i in mv.size(): _slot[mv[i]] = i; _turn[i] = Quaternion()
	if _stretch == 0.0: _fit()
	else: size = tr.get("size", 1.0); _g = tr.get("g", _g)
	reset_pose()
## Works out how a new species reaches the grass: neck angles from its own proportions, stretch from its height.
func _fit() -> void:
	size = rest[id.chest].y / 1.14
	var a := rest[id.neck1]; var b := rest[id.neck2]; var c := rest[id.head]; var n := _tips[id.head]; var up := func(p: Vector3, q: Vector3) -> float: return atan2(q.y - p.y, p.z - q.z)
	_g = Vector4(1.0 + up.call(a, b), 1.3 + up.call(b, c), 1.3 + up.call(c, n), 0.05)
	var need := a.y - 0.05 * size - c.distance_to(n) * sin(1.3) - 0.03; var reach := a.distance_to(b) * sin(1.0) + b.distance_to(c) * sin(1.3)
	_stretch = clampf(need / reach, 0.9, 1.6); _g.w += maxf(need - reach * _stretch, 0.0) / (0.75 * size)
func reset_pose() -> void:
	_last = global_position; _h = Vector2.INF
	for f in hooves: f.pos = _snap(global_transform * f.home); f.yaw = global_rotation.y; f.swing = false; f.normal = _tilt(f.pos); f.lay = f.normal
func _snap(p: Vector3) -> Vector3: return Vector3(p.x, ground.call(p.x, p.z) if ground.is_valid() else 0.0, p.z)
func _tilt(p: Vector3) -> Vector3: return Vector3(_snap(p - Vector3(0.12, 0, 0)).y - _snap(p + Vector3(0.12, 0, 0)).y, 0.24, _snap(p - Vector3(0, 0, 0.12)).y - _snap(p + Vector3(0, 0, 0.12)).y).normalized()
func point(bone: String) -> Vector3: return global_transform * pos[id[bone]]
static func _tab(t: Array[float], v: float) -> float:
	for i in range(1, SPEED.size()):
		if v <= SPEED[i]: return lerpf(t[i - 1], t[i], (v - SPEED[i - 1]) / (SPEED[i] - SPEED[i - 1]))
	return t[-1]
static func _damp(a: float, b: float, k: float, dt: float) -> float: return lerpf(b, a, exp(-k * dt))
static func _euler(p: float, y: float, r: float) -> Basis: return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, p) * Basis(Vector3.BACK, r)
func _put(i: int, b: Basis, p: Vector3) -> void: _bas[i] = b; pos[i] = p
func _child(i: int, p: int, b: Basis, k := 1.0) -> void: _bas[i] = b; pos[i] = pos[p] + _bas[p] * (rest[i] - rest[p]) * k

func update_rig(dt: float) -> void:
	_time += dt; _stages(); _haul = _damp(_haul, haul * (1.0 - fall), 6.0, dt)
	var g := global_transform; var vel := (g.origin - _last) / maxf(dt, 1e-4) if _last.distance_to(g.origin) < 3.0 else Vector3.ZERO; _last = g.origin
	var real := maxf(speed, absf(yaw_rate) * 0.45); var v := real / sqrt(size); var moving := real > 0.12 and fall <= 0.0
	var walk_w := 1.0 - smoothstep(1.9, 2.9, v); var gal := smoothstep(4.6, 6.4, v); var trot_w := (1.0 - walk_w) * (1.0 - gal); if _amble: walk_w = 1.0; gal = 0.0; trot_w = 0.0
	elif _trots == 0.0: walk_w = 1.0 - gal; trot_w = 0.0
	_lay = _damp(_lay, lie * (1.0 - fall), 2.2, dt); var mw := smoothstep(0.05, 0.6, v) * (1.0 - fall)
	var stride := _tab(STRIDE, v) * size * _step * (1.0 - 0.26 * smoothstep(0.10, 0.45, absf(_slope)) * (1.0 - 0.4 * gal)); var duty := _tab(DUTY, v); if _amble: duty = maxf(duty, 0.54)
	var freq := real / stride if moving else 0.0
	if phase + freq * dt >= 1.0: _laps += 1
	phase = fposmod(phase + freq * dt, 1.0); var ph := phase * TAU
	_graze = _damp(_graze, graze * (1.0 - fall), 3.2, dt); _alert = _damp(_alert, alert, 5.0, dt); _curve = _damp(_curve, clampf(yaw_rate * 0.22, -0.32, 0.32), 5.0, dt)
	_tup = _damp(_tup, 1.0 if species == "warthog" and v > 3.2 and fall <= 0.0 else 0.0, 4.0, dt)
	if air >= 0.0: _airborne(dt, g)
	elif fall < 0.16: _hooves(dt, g, vel, moving, freq, duty, walk_w, gal)
	elif fall < 1.0:                                         # no more steps: the hooves are dragged along
		for f in hooves: f.pos = _snap(f.pos + Vector3(vel.x, 0, vel.z) * dt * 0.85); f.swing = false
	# ---- trunk
	var hz: float = rest[id.pelvis].z; var cz: float = rest[id.chest].z - 0.2
	var hp := g * Vector3(0, 0, hz); var fp := g * Vector3(0, 0, cz); var hh := Vector2(_snap(hp).y, _snap(fp).y)
	if _h.is_finite() and air < 0.0: _h += Vector2.ONE * -vel.dot(g.basis.z.normalized()) * tan(clampf(_slope, -0.7, 0.7)) * dt      # it rises and drops with the hill, not after it
	_h = hh if not _h.is_finite() else _h.lerp(hh, 1.0 - exp(-14.0 * dt))
	if fall <= 0.0:
		var sw := 0.30 * size; _cross = _damp(_cross, atan2(_snap(g * Vector3(sw, 0, 0)).y - _snap(g * Vector3(-sw, 0, 0)).y, 2.0 * sw), 9.0, dt)
	_sink = _damp(_sink, clampf(_sink + _over, 0.0, 0.17 * size) * (1.0 - fall) * float(air < 0.0), 30.0 if _over > 0.0 else 3.0, dt); _over = -0.15
	var slope := atan2(_h.y - _h.x, hz - cz); _slope = slope; var heave := sin(_time * 23.0) * 0.05 * struggle
	var pitch := slope * (1.0 - minf(_ro, 1.0)) - (0.30 + 0.22 * rush) * (_kn - _hk) * float(fall > 0.0) + cos(ph - TAU * 0.30) * 0.085 * gal * mw * minf(_bend, 1.5) + sin(2.0 * ph) * 0.008 * trot_w * mw - _g.w * _graze + (cos(air * PI) * 0.30 if air >= 0.0 else 0.0) + sin(_time * 9.0) * 0.10 * struggle + 0.24 * _haul
	var bob := (cos(2.0 * ph - 1.4) * 0.010 * walk_w + cos(2.0 * ph - 2.8) * 0.020 * trot_w + cos(ph - TAU * 0.80) * 0.045 * gal) * mw * size
	var low := (-0.060 * gal * mw - 0.03 * _graze - 0.07 * struggle) * size + sin(_time * lerpf(1.3, 5.0, clampf(v / 8.0, 0, 1))) * 0.003 + heave * 0.4 - _sink + _rise * (1.0 - fall) - _lay * (rest[id.chest].y - 0.17 * size) * 0.86 - 0.11 * size * _haul
	var mid := Vector3(sin(ph + 0.5) * 0.012 * walk_w * mw + heave * 0.6, (_h.x + _h.y) * 0.5 - g.origin.y + low + bob, 0)
	var flex := cos(ph - TAU * 0.86) * gal * mw * _bend; var hy := -cos(ph) * 0.045 * walk_w * mw
	var hr := -cos(ph - TAU * 0.30) * 0.035 * walk_w * mw + clampf(yaw_rate * speed * 0.014, -0.18, 0.18) + _cross * 0.62 * (1.0 - _ro) + sin(_time * 7.0) * 0.10 * struggle - haul_side * 0.17 * _haul
	var s2: int = id.spine2; var m0 := rest[s2]; var mp := m0 + mid
	var b1 := _euler(pitch + flex * 0.09, hy * 0.5 - _curve * 0.3, hr)
	_put(id.root, Basis(), Vector3.ZERO); _put(s2, _euler(pitch, _curve * 0.15, hr), mp)
	var pel := mp - b1 * (m0 - rest[id.spine1]); _put(id.spine1, b1, pel); _put(id.pelvis, _euler(pitch + flex * 0.14, hy - _curve * 0.6, hr), pel)
	_child(id.chest, s2, _euler(pitch - flex * 0.07, -hy * 0.6 + _curve * 0.5, hr))
	if fall > 0.0:                                            # a body on its side follows the ground both ways
		var w := 0.45 * size; var side := _snap(g * Vector3(w, 0, 0)).y - _snap(g * Vector3(-w, 0, 0)).y
		_lie = _lie.slerp(_euler(slope + lifted / (1.1 * size), 0, atan2(side, 2.0 * w) * 0.8), 1.0 - exp(-10.0 * dt))
	# ---- the fall: the whole trunk rolls about the feet and comes to rest on its ribs
	_F = Transform3D()
	if fall > 0.0:
		var e := _ro; var c := Vector3(0, m0.y * 0.80, 0); var base := mid.y - low
		var roll := Basis(Vector3.BACK, -fall_dir * e * 1.52) ; var to := Vector3(fall_dir * m0.y * 0.55 * sin(e * PI * 0.5), base + lerpf(c.y * (1.0 - 0.24 * _kn - 0.20 * _hk), half_width * 0.92, pow(e, 1.25)) + _jolt * 0.05 * size, 0)
		_F = Transform3D(roll, to - roll * (c + Vector3(0, base, 0)))
		var ls := Basis().slerp(_lie, e); var pv := Vector3(0, base, 0); _F = Transform3D(ls, pv - ls * pv + Vector3(0, lifted * 0.5, 0)) * _F
		for i in [id.spine2, id.spine1, id.pelvis, id.chest]: _put(i, _F.basis * _bas[i], _F * pos[i])
	_head(dt, g, ph, walk_w, trot_w, gal, mw, pitch)
	for f in hooves: _leg(f, g, dt, v)
	_tail(ph, gal, mw)
	for i in pos.size():
		var p := _parent[i]
		if p < 0: skel.set_bone_pose_position(i, pos[i]); skel.set_bone_pose_rotation(i, _bas[i].get_rotation_quaternion())
		else:
			var inv := _bas[p].transposed(); skel.set_bone_pose_position(i, inv * (pos[i] - pos[p])); skel.set_bone_pose_rotation(i, (inv * _bas[i]).orthonormalized().get_rotation_quaternion())

## In the air: forelegs folded, hind legs trailing, then all four reach for the ground.
func _airborne(dt: float, g: Transform3D) -> void:
	for f in hooves:
		var h := f.home; var fold := sin(air * PI); h.y += (0.30 if f.fore else 0.14) * size * fold; h.z += (-0.10 if f.fore else 0.42 * (1.0 - air) - 0.10) * size
		f.swing = true; f.t = 0.5; f.pos = f.pos.lerp(g * h - Vector3(0, f.home.y, 0), 1.0 - exp(-22.0 * dt)); f.from = f.pos; f.yaw = g.basis.get_euler().y; f.from_yaw = f.yaw
func _hooves(dt: float, g: Transform3D, vel: Vector3, moving: bool, freq: float, duty: float, walk_w: float, gal: float) -> void:
	var yaw := g.basis.get_euler().y; var hv := Vector3(vel.x, 0, vel.z)
	if hv.length() > speed + 1.5: hv = hv.normalized() * speed
	var busy := false; var worst := -1; var worst_err := 0.10 * size
	for f in hooves: busy = busy or f.swing
	for i in 4:
		var f := hooves[i]; var home := f.home; home.x *= lerpf(1.0, 0.7, gal); home.z += _reach.x if f.fore else _reach.y
		var arm := rest[f.b[0]] - rest[id.spine2]; home.z += (arm.y * sin(_slope) + arm.z * (cos(_slope) - 1.0)) * 0.9; home.x += -arm.y * sin(_cross * 0.62) * 0.8; home.z -= (0.5 + 0.45 * gal) * size * maxf(sin(_slope), 0.0) * smoothstep(0.1, 1.0, speed)      # hooves stay under hips and shoulders on a hill
		if _lay > 0.01: home.z += (-0.20 if f.fore else -0.16) * size * _lay; home.x *= 1.0 + (0.1 if f.fore else 0.9) * _lay
		if f.fore and not _amble and _trots > 0.0: home.z += f.side * 0.13 * size * _graze * (1.0 - smoothstep(0.1, 0.6, speed)); home.x *= 1.0 + 0.35 * _graze
		if moving:
			var p := fposmod(phase - lerpf(lerpf(TROT[i], _walk_t[i], walk_w), _gallop_t[i], gal), 1.0)
			if p < duty:
				if f.swing: f.swing = false; f.t = 0.0; f.pos = _snap(f.pos); f.normal = _tilt(f.pos); hoof_landed.emit(f.pos, clampf(speed * 0.08, 0.1, 1.0))
				if f.pos.distance_to(g * home) > 1.25 * size: f.swing = true; f.from = f.pos; f.from_yaw = f.yaw
			else:
				if not f.swing: f.swing = true; f.from = f.pos; f.from_yaw = f.yaw
				f.t = (p - duty) / (1.0 - duty); var fr := maxf(freq, 0.2); var eta := minf((1.0 - p) / fr, 0.7); var half := minf(duty / fr * 0.5, 0.6)
				var turn := clampf(yaw_rate * (eta + half * 0.8), -0.9, 0.9)
				_swing(f, _snap(g.origin + hv.rotated(Vector3.UP, turn * 0.5) * (eta + half) + (g.basis * home).rotated(Vector3.UP, turn)), yaw + turn, lerpf(lerpf(0.13, 0.08, walk_w), 0.24, gal) * size)
		else:
			var to := _snap(g * home)
			if f.swing:
				f.t += dt / 0.42
				if f.t >= 1.0: f.swing = false; f.pos = to; f.normal = _tilt(to)
				else: _swing(f, to, yaw, 0.07 * size)
			else:
				var e := f.pos.distance_to(to) + absf(angle_difference(f.yaw, yaw)) * 0.12
				if e > worst_err: worst_err = e; worst = i
	if worst >= 0 and not busy and not moving: var f := hooves[worst]; f.swing = true; f.t = 0.0; f.from = f.pos; f.from_yaw = f.yaw
## The line from step to step already follows the hill; only ground that stands above that line needs a higher step.
func _clear(f: Hoof, land: Vector3, lift: float) -> void:
	if f.t < f.seen:
		var up := 0.0; f.over = 0.0
		for k: float in [0.25, 0.5, 0.75]: var q := f.from.lerp(land, k); up = maxf(up, _snap(q).y - q.y)
		f.bump = maxf(minf(up, 0.4 * size) - lift * 0.5, 0.0)
	f.seen = f.t; f.over = lerpf(f.over, f.bump, 0.35)
func _swing(f: Hoof, land: Vector3, yaw: float, lift: float) -> void:
	var e := lerpf(f.t * f.t * (3.0 - 2.0 * f.t), f.t, 0.25); var p := f.from.lerp(land, e); _clear(f, land, lift); p.y += (lift + f.over) * sin(PI * pow(f.t, 0.8)); p.y = maxf(p.y, _snap(p).y + lift * 0.45 * sin(PI * f.t)); f.pos = p; f.yaw = lerp_angle(f.from_yaw, yaw, e)

static func _frame(d: Vector3, side: Vector3) -> Basis: var y := d.normalized(); var x := (side - y * side.dot(y)).normalized(); return Basis(x, y, x.cross(y))
func _aim(i: int, tip: int, to: Vector3, side: Vector3) -> void: _bas[i] = _frame(to - pos[i], side) * _frame(rest[tip] - rest[i], Vector3.RIGHT).transposed()
func _leg(f: Hoof, g: Transform3D, dt: float, v: float) -> void:
	var gi := g.affine_inverse(); var b := f.b; var root := pos[f.parent] + _bas[f.parent] * (rest[b[0]] - rest[f.parent])
	var ball := gi * f.pos + Vector3(0, f.home.y, 0); f.slide = _damp(f.slide, clampf((ball.z - root.z - (f.home.z - rest[b[0]].z)) * (0.34 if f.fore else 0.20), -0.17 * size, 0.17 * size) * (1.0 - fall), 40.0, dt); root += _bas[f.parent].z * f.slide; pos[b[0]] = root      # shoulder and hip glide with the stride
	var fy := Basis(Vector3.UP, f.yaw - g.basis.get_euler().y)
	var lean := atan2(ball.z - root.z - (f.home.z - rest[b[0]].z), maxf(root.y - ball.y, 0.2)); var want: float
	if f.swing:
		if f.fore: want = 1.75 * _fold * smoothstep(0.0, 0.32, f.t) * (1.0 - smoothstep(0.42, 0.92, f.t)) * lerpf(0.62, 1.0, smoothstep(1.0, 6.0, v)) + lean * 0.8
		else: want = 1.05 * _fold * smoothstep(0.0, 0.3, f.t) * (1.0 - smoothstep(0.42, 0.95, f.t)) * lerpf(0.7, 1.0, smoothstep(1.0, 6.0, v)) + lean * 0.75
	else: want = lerpf(lean * (0.95 if f.fore else 0.85), -1.25 if f.fore else -1.1, _lay)
	if fall > 0.0: want = lerpf(want, 1.5 if f.fore else 0.7, _kn if f.fore else _hk); ball += Vector3(0, 0, (0.20 * _kn) if f.fore else (-0.10 * _hk)) * size      # down on its knees
	f.tilt = _damp(f.tilt, want, 30.0 if v > 4.0 else 18.0, dt); var side_ref := Vector3.RIGHT
	var meta := fy * (Basis(Vector3.RIGHT, -f.tilt) * f.meta); var pole := Vector3(f.side * 0.05, 0, 1) if f.fore else Vector3(f.side * 0.14, 0, -1)
	if fall > 0.0:
		var upper := f.side * fall_dir < 0.0; var e := smoothstep(0.36, 0.72, fall) if upper else smoothstep(0.28, 0.64, fall)
		var flop := sin(PI * clampf((fall - 0.62) / 0.24, 0.0, 1.0)); var kick := sin(clampf((fall - 0.84) / 0.16, 0.0, 1.0) * TAU) * 0.05      # legs swing up with the hit and drop, then one last twitch
		var limp := f.home + Vector3(0, 0.10 + (0.06 if upper else 0.0), (-0.24 if f.fore else 0.16) + (0.12 if upper else 0.0) + kick) * size + Vector3(0, 0.05 + 0.05 * sin(_time * 8.0 + f.home.z * 9.0), 0.17 * sin(_time * 8.0 + f.side + f.home.z * 5.0)) * size * thrash * maxf(sin(_time * 1.9 + f.home.z), 0.0); var q := _F * limp
		var floor_y := gi.basis.y.y * (_snap(g * q).y - g.origin.y); q.y = floor_y + (0.13 if upper else 0.07) + flop * (0.30 if upper else 0.07) * size
		ball = ball.lerp(q, e); meta = meta.lerp(_F.basis * (Basis(Vector3.RIGHT, -0.35 if f.fore else 0.25) * f.meta), e); pole = (_F.basis * pole).lerp(pole, 1.0 - e); side_ref = side_ref.lerp(_F.basis.x, e); fy = Basis(fy.get_rotation_quaternion().slerp(_F.basis.get_rotation_quaternion(), e))
	var ankle := ball + meta; var d := ankle - root
	if f.swing and f.t > 0.7 and air < 0.0 and fall <= 0.0: _over = maxf(_over, d.length() - (f.l1 + f.l2) * 0.990)
	if not f.swing and fall <= 0.0:
		_over = maxf(_over, d.length() - (f.l1 + f.l2) * 0.990); ankle = ball + LionRig._roll(meta, root - ball, (f.l1 + f.l2) * 0.996); d = ankle - root
	var dist := clampf(d.length(), absf(f.l1 - f.l2) + 0.02, (f.l1 + f.l2) * 0.998); var u := d.normalized(); ankle = root + u * dist
	pole = (pole - u * pole.dot(u)).normalized(); var x := (f.l1 * f.l1 - f.l2 * f.l2 + dist * dist) / (2.0 * dist); var knee := root + u * x + pole * sqrt(maxf(f.l1 * f.l1 - x * x, 0.0))
	var side := u.cross(pole)
	if side.dot(side_ref) < 0.0: side = -side
	_aim(b[0], b[1], knee, side); pos[b[1]] = knee; _aim(b[1], b[2], ankle, side); pos[b[2]] = ankle
	var ball2 := ankle + (ball - ankle).normalized() * f.l3; _aim(b[2], b[3], ball2, side); pos[b[3]] = ball2
	f.curl = _damp(f.curl, -(f.tilt * 0.7 + 0.25) if f.swing and f.t < 0.75 else 0.0, 24.0, dt); f.lay = f.lay.lerp(Vector3.UP if f.swing and f.t < 0.6 else f.normal, 1.0 - exp(-22.0 * dt)).normalized(); _bas[b[3]] = Basis(Quaternion(Vector3.UP, (gi.basis * f.lay).normalized()).slerp(Quaternion(), fall)) * fy * Basis(Vector3.RIGHT, lerpf(f.curl, -0.7, fall))

func _head(dt: float, g: Transform3D, ph: float, walk_w: float, trot_w: float, gal: float, mw: float, pitch: float) -> void:
	var ly := 0.0; var lp := 0.0
	if look_at_point.is_finite():
		var l := (g.basis.inverse() * (look_at_point - g * pos[id.head])).normalized(); ly = atan2(-l.x, -l.z); ly = clampf(ly, -1.2, 1.2) if absf(ly) < 2.4 else 0.0; lp = clampf(asin(l.y), -0.4, 0.3)
	ly *= lerpf(1.0, 0.3, gal); _look.x = _damp(_look.x, ly * (1.0 - _graze) + _curve, 4.0, dt); _look.y = _damp(_look.y, lp * (1.0 - _graze), 4.0, dt)
	var nod := (sin(2.0 * ph - 0.6) * 0.05 * walk_w + sin(ph - TAU * 0.05) * 0.10 * gal * _nod) * mw; var chew := sin(_time * 2.3) * 0.05 * _graze
	var neck := -0.16 * walk_w * mw * (1.0 - _alert) - 0.10 * trot_w * mw - 0.14 * gal + 0.24 * _alert + sin(_time * 8.0) * 0.28 * struggle; var base := pitch * 0.45 + neck + nod; var tw := sin(_time * 6.3) * 0.4 * struggle; var k := lerpf(1.0, _stretch, _graze)
	var c: int = id.chest; var gsw := sin(_time * 0.45) * 0.22 * _graze
	var n1 := _euler(base * 0.7 - _g.x * _graze, _look.x * 0.28 + gsw * 0.5 + tw * 0.4, 0); var n2 := _euler(base - _g.y * _graze + _look.y * 0.3, _look.x * 0.6 + gsw + tw * 0.8, 0); var hd := _euler(base * 0.35 - nod * 0.5 - _g.z * _graze + chew + _look.y * 0.8 + 0.10 * _alert, _look.x + gsw + tw, sin(_time * 5.1) * 0.3 * struggle)
	var own := false
	if not _clips.is_empty():
		_own = _damp(_own, 1.0 if fall <= 0.0 and struggle < 0.05 else 0.0, 5.0, dt); own = _own > 0.01
		if own:
			_mix(dt, mw, gal if not _amble else smoothstep(2.2, 4.2, speed)); var al := _alert * (1.0 - _tu)
			n1 = _toward(n1, _euler(pitch * 0.45 + 0.17 * al + 0.10 * _haul, _look.x * 0.28, 0) * Basis(_turn[_slot.neck1]))
			n2 = _toward(n2, _euler(pitch * 0.45 + 0.20 * al + _look.y * 0.3, _look.x * 0.6, 0) * Basis(_turn[_slot.neck2]))
			hd = _toward(hd, _euler(pitch * 0.30 + _look.y * 0.8 + 0.06 * al, _look.x, 0) * Basis(_turn[_slot.head]))
	if fall > 0.0:
		var e := smoothstep(0.34, 0.80, fall); var fb := _F.basis; var late := smoothstep(0.58, 0.80, fall) - 0.30 * sin(PI * clampf((fall - 0.80) / 0.14, 0.0, 1.0))      # the head comes down last and bounces once
		n1 = Basis(n1.get_rotation_quaternion().slerp((Basis(Vector3.RIGHT, -0.32 * late) * fb).get_rotation_quaternion(), e)); n2 = Basis(n2.get_rotation_quaternion().slerp((Basis(Vector3.RIGHT, -0.36 * late) * fb).get_rotation_quaternion(), e))
		hd = Basis(hd.get_rotation_quaternion().slerp((Basis(Vector3.BACK, fall_dir * 0.45) * fb * Basis(Vector3.RIGHT, 0.25)).get_rotation_quaternion(), e))
	if bite.is_finite():                                     # the neck reaches up into the jaws, the head hangs from it
		var np := pos[c] + _bas[c] * (rest[id.neck1] - rest[c]); var from := (n1 * (rest[id.neck2] - rest[id.neck1])).normalized(); var goal := (g.affine_inverse() * bite - np).normalized()
		if from.dot(goal) > -0.98: n1 = Basis(Quaternion(from, goal)) * n1
		var dn := (rest[id.head] - rest[id.neck2]).normalized(); var hang := Vector3(goal.x * 0.5, -0.55 + 0.2 * clampf(size, 0.5, 1.0), goal.z * 0.6).normalized()
		n2 = Basis(Quaternion((n1 * dn).normalized(), hang).slerp(Quaternion(), 0.35)) * n1; hd = n2
	_child(id.neck1, c, n1); _child(id.neck2, id.neck1, n2, k); _child(id.head, id.neck2, hd, k)
	for s in ["L", "R"]:
		var sg := 1.0 if s == "R" else -1.0; var fl := maxf(0.0, sin(_time * 1.7 + sg * 2.0) - 0.93) * 6.0 * (1.0 - fall)
		if _trunks: _child(id["ear_" + s], id.head, _bas[id.head] * Basis(Vector3.UP, sg * (0.95 * _alert + (0.10 + 0.13 * sin(_time * 1.5 + sg * 0.3)) * (1.0 - _alert) * (1.0 - fall) + 0.05 * sin(_time * 5.0) * _alert)) * Basis(Vector3.RIGHT, 0.06 * sin(_time * 1.5 - 0.9)))
		if _trunks and own:                                     # the artist's flapping, and spread wide when it means it
			var i: int = id["ear_" + s]; _bas[i] = _toward(_bas[i], _bas[id.head] * Basis(Vector3.UP, sg * 0.85 * _alert * (1.0 - _tu)) * Basis(_part("ear_" + s, "head")))
		elif own: _child(id["ear_" + s], id.head, _bas[id.head] * Basis(_part("ear_" + s, "head")) * Basis(Vector3.UP, sg * (0.3 * _alert - fl)))
		else: _child(id["ear_" + s], id.head, _bas[id.head] * Basis(Vector3.UP, sg * (0.45 * _alert - 0.45 * gal - fl)) * Basis(Vector3.BACK, sg * (0.2 * _alert - 0.25 * _graze)))
		if id.has("ear2_" + s): _child(id["ear2_" + s], id["ear_" + s], _bas[id["ear_" + s]] * (Basis(_part("ear2_" + s, "ear_" + s).slerp(Quaternion(), 1.0 - _own)) if own else Basis()) * Basis(Vector3.UP, -sg * 0.22 * _alert))
	if id.has("jaw"): _child(id.jaw, id.head, _bas[id.head] * (Basis(_part("jaw", "head").slerp(Quaternion(), 1.0 - _own)) if own else Basis(Vector3.RIGHT, -0.16 * clampf(struggle + fall * 0.5, 0.0, 1.0))))
	if _trunks: _trunk(dt, walk_w * mw, ph)
func _toward(a: Basis, b: Basis) -> Basis: return b if _own > 0.995 else Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), _own))
## How a part is turned against the part it hangs from.
func _part(n: String, on: String) -> Quaternion: return _turn[_slot[on]].inverse() * _turn[_slot[n]]
## Standing, walking, running, feeding, threatening: blended into one set of turns. Walk and run keep step with the feet.
func _mix(dt: float, mw: float, run: float) -> void:
	_tu = _damp(_tu, maxf(trunk_up, 1.0 if strike >= 0.0 else 0.0), 4.0, dt)
	if strike >= 0.0: strike += dt; if strike > 1.7: strike = -1.0
	var w := [["idle", 1.0, _time], ["eat", _graze, _time], ["walk", mw * (1.0 - run), -1.0], ["run", mw * run, -1.0]]; if _clips.has("fight"): w.append(["fight", _tu, 2.55 + strike if strike >= 0.0 else 1.65 + 0.25 * sin(_time * 1.6)])
	var from := 0                                             # what is fully covered by a later one need not be worked out
	for i in w.size(): if w[i][1] > 0.99: from = i
	for i in range(from, w.size()):
		var k: float = w[i][1]; if k < 0.01: continue
		var c: Dictionary = _clips[w[i][0]]; var n: int = c.frames; var t: float = w[i][2]; var x := fposmod(t / float(c.secs), 1.0) * n if t >= 0.0 else fposmod((phase + float(c.start) + _laps) / float(c.cycles), 1.0) * n
		var f0 := int(x) % n; var f1 := (f0 + 1) % n; var u := x - floorf(x); var d: PackedFloat32Array = c.turns; var m := _turn.size()
		for j in range(3, m):
			var a := (f0 * m + j) * 4; var b := (f1 * m + j) * 4; var q0 := Quaternion(d[a], d[a + 1], d[a + 2], d[a + 3]); var q1 := Quaternion(d[b], d[b + 1], d[b + 2], d[b + 3])
			if q0.dot(q1) < 0.0: q1 = -q1
			var q := Quaternion(lerpf(q0.x, q1.x, u), lerpf(q0.y, q1.y, u), lerpf(q0.z, q1.z, u), lerpf(q0.w, q1.w, u)).normalized(); _turn[j] = q if i == from else _turn[j].slerp(q, k)
		if i == from: for j in 3: var a := (f0 * m + j) * 4; _turn[j] = Quaternion(d[a], d[a + 1], d[a + 2], d[a + 3]).normalized()
static func _along(t: Array, q: float) -> float: var x := q * (t.size() - 1); var i := mini(int(x), t.size() - 2); return lerpf(t[i], t[i + 1], x - i)
## The trunk: hangs and sways, plucks grass and curls it to the mouth, reaches out to smell, or goes up to trumpet.
func _trunk(dt: float, walk: float, ph: float) -> void:
	if _clips.is_empty(): _tu = _damp(_tu, trunk_up, 4.0, dt)
	_bite_t += dt * _graze; var c := fposmod(_bite_t, 7.0); var curl := smoothstep(2.6, 4.0, c) * (1.0 - smoothstep(5.2, 6.6, c)) * _graze * (1.0 - _tu); var pull := smoothstep(0.6, 1.4, c) * (1.0 - smoothstep(1.9, 2.6, c)) * _graze
	var b := _bas[id.head]; var level := -b.get_euler().x * 0.7      # hangs by its own weight, whatever the head does
	var sm := 0.0
	for i in _trunks:
		var q := float(i) / (_trunks - 1); var part := 5.0 / _trunks; var up := _along([0.95, 0.75, 0.35, -0.55, -0.75], q) * _tu * part * (1.0 - _own); var smell := _along([0.10, 0.22, 0.30, 0.35, 0.30], q) * _alert * (1.0 - _tu) * part
		var p := (level if i == 0 else 0.0) + up + smell + part * (-(0.18 + 0.72 * q) * curl + sin(_time * 3.0 + q * 4.0) * 0.05 * pull + (0.10 * q) * pull + sin(ph * 2.0 - 2.4 * q) * 0.035 * walk + sin(_time * 7.0 + q * 4.0) * 0.25 * struggle - 0.12 * fall)
		if _own > 0.01:                                          # it hangs by its own weight: only the turn of the head goes into it, not the hill
			sm += smell; var mine := _euler(sm, _look.x, 0) * Basis(_turn[_slot["trunk%d" % (i + 1)]]); b = _toward(b * _euler(p, 0, 0), mine) if _own < 0.995 else mine; _child(id["trunk%d" % (i + 1)], id.head if i == 0 else id["trunk%d" % i], b); continue
		b = b * _euler(p, 0, (sin(_time * 0.7 - q * 1.4) * 0.05 + sin(ph - q * 1.6) * 0.07 * walk) * (1.0 - _tu) * part); var ti: int = id["trunk%d" % (i + 1)]; _child(ti, id.head if i == 0 else id["trunk%d" % i], b)
		if fall > 0.4:                                           # it comes to rest on the ground, not in it
			var d := b * (_tips[ti] - rest[ti]); var lack := lerpf(0.17, 0.08, q) - (pos[ti].y + d.y)
			if lack > 0.0: b = Basis(Quaternion(d.normalized(), Vector3(d.x, d.y + lack, d.z).normalized())) * b; _bas[ti] = b
func _tail(ph: float, gal: float, mw: float) -> void:
	var b := _bas[id.pelvis]; var sw := (sin(_time * 1.9) * 0.22 + maxf(0.0, sin(_time * 0.6) - 0.6) * sin(_time * 8.0) * 0.9) * (1.0 - gal) * (1.0 - fall) + sin(ph) * 0.2 * gal
	if _tails > 3:                                           # a cat: long, low, lifted at the tip, a rudder at speed
		for i in _tails:
			var q := float(i) / _tails; var bend := (-0.10 + 0.17 * q) * (1.0 - 0.6 * gal) - (0.16 if i < 2 else -0.05) * gal * mw + (-0.12 if perch and i < 3 else 0.0) + (0.42 if i == 0 else -0.02) * _lay * float(not perch); var side := sin(_time * 1.3 - q * 2.6) * 0.07 * (1.0 - 0.5 * gal) + _curve * -0.5 * (0.4 + gal) + sin(ph - q * 2.0) * 0.05 * mw
			b = b * _euler(bend * (1.0 - fall), side * (1.0 - fall), 0.0); _child(id["tail%d" % (i + 1)], id.pelvis if i == 0 else id["tail%d" % i], b)
		return
	if _own > 0.01:
		for i in 3: var mine := _bas[id.pelvis] * Basis(_part("tail%d" % (i + 1), "pelvis")); b = _toward(_bas[id.pelvis], mine); _child(id["tail%d" % (i + 1)], id.pelvis if i == 0 else id["tail%d" % i], b)
		return
	for i in 3:
		b = b * _euler(-(0.55 * gal * mw + 0.10 * mw) / (1.0 + i * 0.4) * (1.0 - fall), 0, sw * (0.5 + 0.35 * i)); if i == 0: b = Basis(b.x.normalized(), -2.75 * _tup) * b
		_child(id["tail%d" % (i + 1)], id.pelvis if i == 0 else id["tail%d" % i], b)
