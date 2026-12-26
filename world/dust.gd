extends Node3D
var _p: Array[GPUParticles3D] = []
var _i := 0
func _ready() -> void:
	add_to_group("dust")
	var q := QuadMesh.new(); q.size = Vector2(0.5, 0.5); var m := StandardMaterial3D.new(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.roughness = 1.0
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.55)); gr.set_color(1, Color(1, 1, 1, 0)); g.gradient = gr; m.albedo_texture = g; q.material = m
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 75.0; pm.initial_velocity_min = 0.3; pm.initial_velocity_max = 1.1; pm.gravity = Vector3(0.2, 0.15, 0); pm.damping_min = 1.0; pm.damping_max = 2.0; pm.scale_min = 0.4; pm.scale_max = 1.3; pm.color = Color(0.50, 0.40, 0.30, 0.20)
	var c := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, 0.8)); cv.add_point(Vector2(1, 0.0)); c.curve = cv; pm.alpha_curve = c
	for i in 12:
		var p := GPUParticles3D.new(); p.amount = 9; p.lifetime = 0.9; p.one_shot = true; p.explosiveness = 0.95; p.emitting = false; p.process_material = pm; p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); _p.append(p)
func puff(pos: Vector3, _s: float) -> void:
	if Weather.damp > 0.35: return      # wet ground does not rise
	var p := _p[_i]; _i = (_i + 1) % _p.size(); p.global_position = pos; p.restart()
