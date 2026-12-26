class_name Tourist
extends Node3D
## A visitor of the park, or the guide who drives them. Bodies and movements: Microsoft Rocketbox (MIT), made ready by build_tourists.gd.
## Arms that hold something to the eyes, and heads that follow the lion, are worked out here on top of the movement.
const DIR := "res://people/tourists/"
const WOMEN := ["female_adult_01", "female_adult_04", "female_adult_08", "female_adult_17"]
const MEN := ["male_adult_01", "male_adult_05", "male_adult_14"]
const GUIDE := "male_adult_12"
const STRIDE := {walk = [1.01, 1.21], run = [2.88, 2.76]}      # metres a second the feet are made for: men, women
var pace := 0.0; var woman := false; var who := ""; var doing := ""; var thing := ""
var sk: Skeleton3D; var moves: AnimationPlayer
var _up := 0.0; var _want := 0.0                 # hands at the eyes: 0 .. 1
var _spot := Vector3.INF; var _turn := Vector2.ZERO; var _item: Node3D; var _b := {}; var _reach := []; var _lag := 0.0
static var _last := ""
static func make(w: String, sd := 0, face := "") -> Tourist:
	var t := Tourist.new(); t.who = w; var all: Array = WOMEN if w.ends_with("_f") else MEN if w.ends_with("_m") else WOMEN + MEN; var i := sd % all.size(); if all[i] == _last: i = (i + 1) % all.size()      # not the same face twice in a row
	var body: String = face if face != "" else GUIDE if w == "guide" else all[i]; if w != "guide": _last = body
	t.woman = body.begins_with("female"); var n: Node3D = (load(DIR + body + ".scn") as PackedScene).instantiate(); t.add_child(n); t.scale = Vector3.ONE * (0.965 + 0.06 * fposmod(sd * 0.37, 1.0))
	t.sk = n.get_node("Turn/Skeleton"); t.moves = n.get_node("Turn/Moves"); t.moves.add_animation_library("p", load(DIR + ("moves_f.res" if t.woman else "moves_m.res")))
	(n.get_node("Turn/Skeleton/Body") as GeometryInstance3D).visibility_range_end = 420.0
	for b in ["Head", "Neck", "Spine2", "L Thigh", "L Calf", "R Thigh", "R Calf", "L UpperArm", "L Forearm", "L Hand", "R UpperArm", "R Forearm", "R Hand"]: t._b[b] = t.sk.find_bone("Bip01 " + b)
	for b in ["MJaw", "MUpperLip", "LMouthCorner", "RMouthCorner", "MBottomLip"]: var i2 := t.sk.find_bone("Bip01 " + b); t._m[b] = [i2, t.sk.get_bone_rest(i2)]
	t._reach = [t.sk.get_bone_rest(t._b["L Forearm"]).origin.length(), t.sk.get_bone_rest(t._b["L Hand"]).origin.length()]
	t.moves.mixer_applied.connect(t._after); t.act("stand", 0.0); t.moves.seek(randf() * 3.0); return t
func act(what: String, blend := 0.35) -> void:
	if what == doing: return
	doing = what; _want = 1.0 if what in ["photo", "binoculars"] else 0.0; if blend <= 0.0: _up = _want
	var a: String = {photo = "stand", binoculars = "stand", listen = "look", point = "talk", sit = "ride", jog = "run"}.get(what, what); if not moves.has_animation("p/" + a): a = "stand"
	if a == "stand" and not woman and randf() < 0.3: a = "look"
	if moves.current_animation != "p/" + a: moves.play("p/" + a, blend); if a in ["stand", "talk", "ride", "phone"]: moves.seek(randf() * moves.current_animation_length)
	_dress()
func hold(t: String) -> void: thing = t; _dress()
func look_at_point(p: Vector3) -> void: _spot = p
func look_away() -> void: _spot = Vector3.INF
func feet(_w: Node) -> void: pass
## Faints backwards, stiff as a board, or gets up again.
func fall(on: bool) -> void: _lie = on
var slope := 0.0                         # how the ground rises behind them, where they will lie
var still := false; var wild := 0.0; var _lie := false; var _down := 0.0; var _flap := 0.0; var _clock := randf() * 9.0
## Themselves again, at once.
func compose() -> void: still = false; wild = 0.0; _flap = 0.0; _lie = false; _down = 0.0; _tilt()
func _tilt() -> void:
	var k := _down * _down * _down if _lie else smoothstep(0.0, 1.0, _down); if _lie and _down >= 1.0: k = 1.0
	var n: Node3D = get_child(0); n.rotation.x = k * (1.56 - slope); n.position = Vector3(0, 0.05 * k + 0.05 * sin(PI * clampf(_since - 0.8, 0.0, 0.3) / 0.3) * float(_lie), 0.0)
var _since := 9.0
## Speaks: how far the mouth is open and its shape, both 0 .. 1. To be told again every moment.
func mouth(open: float, shape: float) -> void: _say = Vector2(open, shape); _said = 0.12
var _m := {}; var _say := Vector2(0.0, 0.5); var _said := 0.0; var _lips := Vector2(0.0, 0.5); var _still := true; var _chat := randf() * 50.0
func _speak() -> void:
	_said -= _lag; var go := _say if _said > 0.0 else Vector2(0.0, 0.5)
	if _said <= 0.0 and doing == "talk" and not Mouths.busy: _chat += _lag; go = Vector2(clampf(0.1 + 0.55 * sin(_chat * 15.0) * sin(_chat * 8.3), 0.0, 0.5) * smoothstep(-0.3, 0.1, sin(_chat * 1.3) + 0.4 * sin(_chat * 2.9)), 0.5 + 0.35 * sin(_chat * 6.1))      # small talk that nobody hears
	_lips = _lips.lerp(go, 1.0 - exp(-26.0 * _lag)); var o := _lips.x
	if o < 0.01 and go.x <= 0.0: if _still: return
	_still = o < 0.01 and go.x <= 0.0; if _still: o = 0.0
	var talks := smoothstep(0.0, 0.25, o); var wide := (_lips.y - 0.5) * 2.0 * talks; var tight := maxf(-wide, 0.0)
	var jaw: Array = _m.MJaw; sk.set_bone_pose_rotation(jaw[0], jaw[1].basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, o * 0.23))
	# in the space of the head x is up, y is forward, z is to the left
	for s in [["LMouthCorner", 1.0], ["RMouthCorner", -1.0]]: var c: Array = _m[s[0]]; sk.set_bone_pose_position(c[0], c[1].origin + Vector3(-0.006 * o, 0.004 * tight, s[1] * 0.0045 * wide))
	var up: Array = _m.MUpperLip; sk.set_bone_pose_position(up[0], up[1].origin + Vector3(0.0022 * o, 0.004 * tight, 0.0)); var low: Array = _m.MBottomLip; sk.set_bone_pose_position(low[0], low[1].origin + Vector3(0.004 * tight, 0.0, 0.0))
## What they carry: a camera or binoculars on a strap, a phone only while it is used.
func _dress() -> void:
	var need := thing; if doing == "phone": need = "phone"
	if need == "phone" and not doing in ["phone", "photo"]: need = ""
	if _item and _item.name == need: return
	if _item: _item.queue_free(); _item = null; _straps.clear()
	if need == "": return
	_item = Node3D.new(); _item.name = need; sk.add_child(_item); var dark := _paint(Color(0.045, 0.045, 0.05), 0.55); var lens := _paint(Color(0.02, 0.025, 0.035), 0.12)
	if need != "phone": for s in [-1.0, 1.0]: _strap(Vector3(s * 0.060, 0.03, 0.0), Basis(Vector3.RIGHT, -0.5) * Vector3(s * 0.075, 0.33, -0.135))
	if need == "camera": _box(Vector3(0.126, 0.084, 0.056), Vector3.ZERO, dark); _box(Vector3(0.055, 0.03, 0.05), Vector3(0, 0.058, 0), dark); _tube(0.036, 0.12, Vector3(0, -0.004, 0.085), dark); _tube(0.031, 0.004, Vector3(0, -0.004, 0.147), lens); _box(Vector3(0.026, 0.066, 0.026), Vector3(-0.052, -0.004, 0.028), dark)
	elif need == "binoculars": for x in [-0.034, 0.034]: _tube(0.026, 0.12, Vector3(x, 0, 0.03), dark); _tube(0.021, 0.004, Vector3(x, 0, 0.092), lens); _tube(0.018, 0.05, Vector3(x, 0, -0.05), dark)
	else: _box(Vector3(0.074, 0.152, 0.009), Vector3.ZERO, lens)
	for m in _item.get_children(): (m as GeometryInstance3D).visibility_range_end = 60.0
var _straps: Array[Node3D] = []
func _strap(a: Vector3, b: Vector3) -> void: var m := BoxMesh.new(); m.size = Vector3(0.016, a.distance_to(b), 0.003); _part(m, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5), _paint(Color(0.05, 0.045, 0.04), 0.8)); _straps.append(_item.get_child(-1))
static func _paint(c: Color, r: float) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; return m
func _box(s: Vector3, p: Vector3, m: Material) -> void: var b := BoxMesh.new(); b.size = s; _part(b, Transform3D(Basis(), p), m)
func _tube(r: float, l: float, p: Vector3, m: Material) -> void: var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = l; c.radial_segments = 14; c.rings = 1; _part(c, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p), m)
func _part(mesh: Mesh, x: Transform3D, m: Material) -> void: var i := MeshInstance3D.new(); i.mesh = mesh; i.transform = x; i.material_override = m; _item.add_child(i)
func _process(dt: float) -> void:
	_lag = dt; _up = move_toward(_up, _want, dt * 1.9); _clock += dt; _flap = move_toward(_flap, wild, dt * 4.0)
	if _lie or _down > 0.0: _since = _since + dt if _down > 0.0 else 0.0; _down = move_toward(_down, 1.0 if _lie else 0.0, dt / (0.8 if _lie else 1.7)); _tilt()
	moves.speed_scale = clampf(pace / (STRIDE[doing][int(woman)] * scale.x), 0.3, 1.9) if STRIDE.has(doing) else 1.0
	if still or _lie and _since > 0.7: moves.speed_scale = 0.0001      # not before the last movement has faded out
## After the movement has set all bones: turn the head, then raise the arms. In the skeleton's own space people look towards +Z.
func _after() -> void:
	if not is_inside_tree(): return
	_speak(); var head: int = _b.Head; var hx := sk.get_bone_global_pose(head); var chest := sk.get_bone_global_pose(_b.Spine2); var go := Vector2.ZERO
	if _spot.is_finite():
		var d := sk.global_transform.affine_inverse() * _spot - hx.origin; if d.z > -0.3 * Vector2(d.x, d.z).length(): go = Vector2(clampf(atan2(d.x, d.z), -1.25, 1.25), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.4, 0.5))
	_turn = _turn.lerp(go, 1.0 - exp(-4.0 * _lag))
	if _turn.length() > 0.004:
		for k in [["Neck", 0.4], ["Head", 0.6]]: _rotate(_b[k[0]], Basis(Vector3.UP, _turn.x * k[1]) * Basis(Vector3.RIGHT, _turn.y * k[1]))
		hx = sk.get_bone_global_pose(head)
	var look := Basis(Vector3.UP, _turn.x) * Basis(Vector3.RIGHT, _turn.y); var eyes := hx.origin + look * Vector3(0, 0.085, 0.0); var k := smoothstep(0.0, 1.0, _up)
	var by_eye := Transform3D(look, eyes + look * Vector3(0, -0.012 if thing != "phone" else -0.03, {camera = 0.165, binoculars = 0.175, phone = 0.36}.get(thing, 0.2)))
	if _item:
		var rest := Transform3D(Basis(Vector3.RIGHT, 0.5), chest.origin + Vector3(0, -0.10, 0.19 if not woman else 0.20)); _item.transform = rest.interpolate_with(by_eye, k)
		for q in _straps: q.visible = k < 0.05
		if doing == "phone": var h := sk.get_bone_global_pose(_b["R Hand"]); _item.transform = Transform3D(h.basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2.0), h.origin + h.basis.x.normalized() * 0.085)
	if _flap > 0.01: for s: float in [-1.0, 1.0]: _arm("L" if s > 0.0 else "R", hx.origin + Vector3(s * (0.27 + 0.08 * sin(_clock * 13.0 + s)), 0.34 + 0.12 * sin(_clock * 11.0 + s * 1.7), 0.10), s, _flap)      # arms in the air
	if _down > 0.01: _limp()
	if k > 0.001: for s: float in [-1.0, 1.0]: _arm("L" if s > 0.0 else "R", by_eye * Vector3(s * {camera = 0.058, binoculars = 0.052}.get(thing, 0.034), -0.015, 0.012), s, k)
## Arms wide, one knee up.
func _limp() -> void:
	var k := smoothstep(0.0, 1.0, _down); var knees := sin(PI * _down) * 0.55
	for s: float in [-1.0, 1.0]:
		var c := "L " if s > 0.0 else "R "; _rotate(_b[c + "UpperArm"], Basis(Vector3.BACK, s * 1.05 * k) * Basis(Vector3.RIGHT, -0.12 * k)); var b := knees + (0.42 * k if s > 0.0 else 0.0); _rotate(_b[c + "Thigh"], Basis(Vector3.RIGHT, -b)); _rotate(_b[c + "Calf"], Basis(Vector3.RIGHT, b * 1.9))
	_rotate(_b.Head, Basis(Vector3.BACK, 0.22 * k))
func _rotate(bone: int, turn: Basis) -> void:
	var g := sk.get_bone_global_pose(bone); var up := sk.get_bone_global_pose(sk.get_bone_parent(bone)); sk.set_bone_pose_rotation(bone, (up.basis.orthonormalized().inverse() * turn * g.basis.orthonormalized()).get_rotation_quaternion())
## Two bones that bring the hand to a point, with the elbow down and a little out.
func _arm(s: String, goal: Vector3, side: float, k: float) -> void:
	var u: int = _b[s + " UpperArm"]; var f: int = _b[s + " Forearm"]; var h: int = _b[s + " Hand"]; var a := sk.get_bone_global_pose(u).origin
	goal = sk.get_bone_global_pose(h).origin.lerp(goal + Vector3(side * 0.012, -0.10, -0.035), k); var l1: float = _reach[0]; var l2: float = _reach[1]; var v := goal - a; var d := clampf(v.length(), 0.05, (l1 + l2) * 0.995); var dir := v.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var off := sqrt(maxf(l1 * l1 - along * along, 0.0)); var pole := Vector3(side * 0.28, -1.0, 0.1); pole = (pole - dir * pole.dot(dir)).normalized()
	var was := sk.get_bone_global_pose(f).origin - a; var bend := (was - dir * was.dot(dir)); if bend.length() > 0.01: pole = bend.normalized().slerp(pole, k)
	var elbow := a + dir * along + pole * off; _point(u, elbow); _point(f, a + dir * d)
## Turns a bone so that its child comes to lie towards a point.
func _point(bone: int, to: Vector3) -> void:
	var g := sk.get_bone_global_pose(bone); var child: int = -1; for c in sk.get_bone_children(bone): if c in _b.values(): child = c
	var now := (sk.get_bone_global_pose(child).origin - g.origin).normalized(); var then := (to - g.origin).normalized(); if now.dot(then) > 0.99999: return
	_rotate(bone, Basis(Quaternion(now, then)))
