class_name Guest
extends Node3D
## A tourist from the player's own model, with the same handles as a Tourist. Animations are found by name; without any it just stands.
const TALL := 1.72
const NAMES := {stand = ["stand", "idle"], walk = ["walk"], run = ["run", "jog", "walk"], ride = ["ride", "sit", "drive"], sit = ["sit"], photo = ["photo", "camera", "idle"], binoculars = ["binocular", "photo", "idle"], phone = ["phone", "photo", "idle"], point = ["point", "idle"], talk = ["talk", "idle"]}
var pace := 0.0
var _anim: AnimationPlayer
static func of(s: PackedScene) -> Guest:
	var g := Guest.new(); var n: Node3D = s.instantiate(); g.add_child(n); var b := CarKit._bounds(n, g); var k := TALL / maxf(b.size.y, 0.01)
	n.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * n.transform; b = CarKit._bounds(n, g); n.position.y -= b.position.y
	var found := n.find_children("*", "AnimationPlayer", true, false); if not found.is_empty(): g._anim = found[0]
	return g
func act(what: String, blend := 0.35) -> void:
	if _anim == null: return
	for part: String in NAMES.get(what, [what]) + ["stand", "idle"]:
		for a in _anim.get_animation_list():
			if a.to_lower().contains(part): _anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR; _anim.play(a, blend); return
func hold(_thing: String) -> void: pass
func look_at_point(_p: Vector3) -> void: pass
func look_away() -> void: pass
func feet(_w: Node) -> void: pass
