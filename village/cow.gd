class_name Cow
extends Prey
## One zebu of a village herd. It knows its place in the line when the herd is led, and carries a coat of its own.
## main colour, colour of the patches, how much of them, dark points, pale belly, how often
const COATS := [[Color(0.41, 0.245, 0.155), Color(0.84, 0.79, 0.71), 0.0, 0.55, 0.35], [Color(0.64, 0.51, 0.375), Color(0.88, 0.84, 0.77), 0.0, 0.50, 0.55], [Color(0.80, 0.765, 0.70), Color(0.30, 0.27, 0.25), 0.0, 0.34, 0.25],
	[Color(0.115, 0.098, 0.090), Color(0.82, 0.78, 0.71), 0.0, 0.35, 0.10], [Color(0.82, 0.785, 0.72), Color(0.105, 0.088, 0.080), 0.62, 0.30, 0.15], [Color(0.40, 0.235, 0.15), Color(0.84, 0.79, 0.71), 0.52, 0.45, 0.30],
	[Color(0.31, 0.185, 0.125), Color(0.84, 0.79, 0.71), 0.0, 0.85, 0.20], [Color(0.115, 0.098, 0.090), Color(0.82, 0.78, 0.71), 0.55, 0.25, 0.10], [Color(0.58, 0.57, 0.545), Color(0.84, 0.80, 0.73), 0.0, 0.80, 0.35], [Color(0.52, 0.35, 0.235), Color(0.86, 0.82, 0.75), 0.30, 0.45, 0.45]]
static var _bell: AudioStream
var slot := 0                     # place in the line, 0 walks first
var side := 0.0                   # how far beside the path
var _ring: AudioStreamPlayer3D
func _ready() -> void:
	super._ready(); _voice.unit_size = 9.0; rig.skel.get_node("Horn").visible = false; var r := RandomNumberGenerator.new(); r.seed = hash([slot, 77]); var body: MeshInstance3D = rig.skel.get_node("Body")
	var c: Array = COATS[slot % COATS.size()]; var tone := r.randf_range(0.88, 1.10); var h := r.randf(); side = r.randf_range(-1.0, 1.0)
	body.set_instance_shader_parameter("coat", (c[0] as Color) * tone); body.set_instance_shader_parameter("second", c[1]); body.set_instance_shader_parameter("marks", Vector4(r.randf(), c[2], c[3], c[4])); body.set_instance_shader_parameter("hump", r.randf_range(-0.035, 0.035))
	_horn = "Horn" if h < 0.40 else "Horn 2" if h < 0.70 else "Horn 3"; _dress()
	if not young and slot % 5 == 0:                                         # a few wear a bell
		_ring = AudioStreamPlayer3D.new(); _ring.stream = load("res://village/bell.wav"); _ring.unit_size = 5.0; _ring.max_distance = 140.0; _ring.position.y = 0.8; add_child(_ring); rig.hoof_landed.connect(_clank)
var _horn := ""
## Its size is known (again: a saved game sets it later). Calves have no horns and a big head.
func sized() -> void: super.sized(); _dress()
func _dress() -> void:
	if _horn.is_empty(): return
	for n: String in ["Horn", "Horn 2", "Horn 3"]: rig.skel.get_node(n).visible = n == _horn and not young
	rig.skel.set_bone_pose_scale(rig.id.head, Vector3.ONE * (1.16 if young else 1.0))
func title() -> String: return "Calf" if young else "Cow"
func _clank(_at: Vector3, s: float) -> void:
	if alive() and not _ring.playing and randf() < 0.25 + s and herd.cam_dist(position) < 110.0: _ring.pitch_scale = 0.86 + 0.03 * slot + randf_range(-0.02, 0.02); _ring.volume_db = lerpf(-14.0, -4.0, s); _ring.play()
func say(chance := 1.0) -> void:
	if randf() < chance and not _voice.playing: _voice.pitch_scale = randf_range(1.12, 1.34); _voice.volume_db = -5.0; _voice.play()
## Led: to its place in the line behind the first. Otherwise it feeds as any grazer, a little lazier.
func _feed(dt: float) -> float:
	var g := herd as Cattle
	if g == null: return super._feed(dt) * 0.85
	var rest := g.at_home() and slot % 5 != 4 and Savanna.daylight < 0.5 and speed < 0.1 and p2().distance_to(g.spot(slot, 0.0)) < 2.5      # in the pen at night they lie down and chew
	rig.lie = 1.0 if rest else 0.0
	if rest: rig.graze = 0.0; return 0.0
	if not g.led and not g.at_home(): return super._feed(dt) * 0.85
	var to := g.place_of(self) - p2(); var d := to.length(); _goal = p2() + to; rig.graze = 0.0; _timer = randf_range(0.0, 3.0)
	if d < 0.9: return 0.0
	_way = to / d; return clampf(0.75 + d * 0.28, 0.0, g.pace * 1.45)
func _move(dt: float, want: Vector2, goal: float) -> void:
	if speed > 6.0: breath = maxf(breath - dt / 16.0, 0.0)      # soon out of breath
	if state == FLEE: goal *= lerpf(0.55, 1.0, smoothstep(0.0, 0.3, breath))
	if state != GRAZE: rig.lie = 0.0
	if rig.lie == 0.0 and rig._lay > 0.4: goal = 0.0          # up on its feet first
	super._move(dt, want, goal)
