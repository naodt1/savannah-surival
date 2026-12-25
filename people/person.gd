class_name Person
extends Node3D
## STAND-IN for testing only: a coloured post with arms. The real one comes from the people helper.
signal landed; signal released(from: Transform3D)
var pace := 0.0; var beat := 0.0; var who := ""; var doing := ""; var thing := ""; var _body: Node3D; var _arm: Node3D; var _t := 0.0; var _air := false
static func make(w: String, sd: int) -> Person:
	var p := Person.new(); p.who = w; p.name = w + str(sd); p._body = Node3D.new(); p.add_child(p._body); var h: float = {girl = 1.2, boy = 1.3, moran = 1.82, old_woman = 1.55}.get(w, 1.7)
	var c := MeshInstance3D.new(); var m := CapsuleMesh.new(); m.radius = 0.2; m.height = h; m.radial_segments = 10; c.mesh = m; c.position.y = h / 2; var s := StandardMaterial3D.new(); s.albedo_color = {woman = Color(0.15, 0.2, 0.6), girl = Color(0.6, 0.3, 0.1), old_woman = Color(0.4, 0.1, 0.4)}.get(w, Color(0.65, 0.06, 0.05)); c.material_override = s; p._body.add_child(c)
	p._arm = Node3D.new(); p._arm.position = Vector3(0.25, h * 0.75, 0); p._body.add_child(p._arm); var st := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.03, 1.7, 0.03); st.mesh = b; st.position = Vector3(0.05, 0, -0.1); p._arm.add_child(st); return p
func act(n: String, _blend := 0.35) -> void: if n != doing: doing = n; _t = 0.0
func hold(t: String) -> void: thing = t; _arm.visible = t in ["stick", "spear", "rungu"]
func look_at_point(_p: Vector3) -> void: pass
func look_away() -> void: pass
func feet(_w) -> void: pass
func _process(dt: float) -> void:
	_t += dt; _body.scale.y = 0.55 if doing in ["sit", "squat"] else 1.0; var j := maxf(sin(beat * TAU), 0.0) if doing == "jump" else 0.0; _body.position.y = j * 0.5; if _air and j <= 0.0: landed.emit()
	_air = j > 0.0; _arm.rotation.x = -2.2 if doing in ["shout", "throw"] else 0.0; _body.rotation.z = sin(beat * TAU) * 0.1 if doing == "sway" else 0.0
	if doing == "throw" and _t > 0.4 and _t - dt <= 0.4: released.emit(global_transform.translated_local(Vector3(0.25, 1.8, -0.3)))
