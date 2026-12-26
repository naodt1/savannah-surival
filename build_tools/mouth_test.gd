extends Node3D
## Run: godot --path . res://build_tools/mouth_test.tscn      Close pictures of faces: mouth shut, open, broad and round, and while a real line is spoken.
func _ready() -> void:
	var out := ProjectSettings.globalize_path("res://build_tools/out/mouth_"); var w := WorldEnvironment.new(); w.environment = Environment.new(); w.environment.background_mode = Environment.BG_COLOR; w.environment.background_color = Color(0.45, 0.5, 0.55); w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; w.environment.ambient_light_color = Color.WHITE; w.environment.ambient_light_energy = 0.5; add_child(w)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.7, 0.5 + PI, 0); add_child(s); var c := Camera3D.new(); c.fov = 16.0; c.near = 0.02; add_child(c); c.current = true
	var folk: Array[Node3D] = [Tourist.make("a", 1, "female_adult_01"), Tourist.make("a", 1, "male_adult_05"), Tourist.make("a", 1, "male_adult_12"), Person.make("man", 3), Person.make("woman", 5)]
	for i in folk.size(): add_child(folk[i]); folk[i].position = Vector3(i * 3.0, 0, 0); folk[i].call("act", "stand", 0.0)
	for i in folk.size():
		var f := folk[i]; await get_tree().create_timer(0.3).timeout; var h: Vector3
		if f is Tourist: h = f.sk.global_transform * f.sk.get_bone_global_pose(f._b.Head).origin
		else: h = f._sk.global_transform * f._sk.get_bone_global_pose(4).origin
		c.look_at_from_position(h + Vector3(0.45, 0.06, -1.05), h + Vector3(0, 0.05, 0)); var pics: Array[Image] = []
		for q: Array in [["shut", 0.0, 0.5], ["open", 1.0, 0.5], ["broad", 0.6, 1.0], ["round", 0.6, 0.0], ["line", -1.0, 0.0]]:
			var t := 0.0
			for k in 30: await get_tree().process_frame; var m := Vector2(q[1], q[2]) if q[1] >= 0.0 else Mouths.at("cl_zip1", 0.3 + k / 60.0); f.call("mouth", m.x, m.y)
			await RenderingServer.frame_post_draw; pics.append(get_viewport().get_texture().get_image())
		var z := pics[0].get_size(); var a := Image.create_empty(z.x * 5 / 2, z.y, false, pics[0].get_format()); for k in 5: a.blit_rect(pics[k], Rect2i(z.x / 4, 0, z.x / 2, z.y), Vector2i(k * z.x / 2, 0))
		a.save_png(out + "%d.png" % i)
	print("DONE"); get_tree().quit()
