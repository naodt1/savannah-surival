extends Node3D
## Pictures of the car alone, in the game's own light. godot --path . --script? no: run res://build_tools/car_studio.tscn -- hour names...
var out := ProjectSettings.globalize_path("res://build_tools/out/s_")
const V := {front = [Vector3(-3.6, 1.5, -5.2), Vector3(0, 1.05, -0.3), 38.0], side = [Vector3(8.2, 1.5, 0), Vector3(0, 1.2, 0), 36.0], back = [Vector3(3.6, 1.7, 5.4), Vector3(0, 1.1, 0.3), 38.0], face = [Vector3(0.4, 1.2, -5.4), Vector3(0, 1.05, -1.0), 32.0], close = [Vector3(2.4, 1.3, -3.4), Vector3(0.6, 0.85, -1.4), 40.0], wheel = [Vector3(2.4, 0.6, -1.6), Vector3(0.8, 0.5, -1.5), 32.0], inside = [Vector3(1.75, 1.75, 0.6), Vector3(-0.2, 1.15, -0.5), 55.0], cab = [Vector3(0.0, 1.62, 0.65), Vector3(0.2, 1.15, -1.0), 70.0], top = [Vector3(2.5, 5.0, 3.5), Vector3(0, 1.5, 0), 40.0], far = [Vector3(-24, 2.0, -30), Vector3(0, 1.2, 0), 20.0], rear = [Vector3(-0.3, 1.4, 5.6), Vector3(0, 1.15, 1), 34.0]}
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var M: Node3D = load("res://main.gd").new(); M.day = null
	M._sky(); for c in M.get_children(): M.remove_child(c); add_child(c)
	var day: Daytime = M.day; day.frozen = true; day.hour = float(a[0]) if a.size() else 9.0; day.night_eyes = false; day._eyes = 0.0; day.apply()
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); pm.subdivide_depth = 20; pm.subdivide_width = 20; g.mesh = pm; var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.42, 0.33, 0.22); sm.roughness = 1.0; g.material_override = sm; add_child(g)
	var car: Node3D = load("res://visitors/safari_car.scn").instantiate(); add_child(car)
	if day.hour > 18.2 or day.hour < 6.6: for x in car.get_children(): x.set_instance_shader_parameter("lamps", 1.0)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; await get_tree().process_frame
	for n: String in (a.slice(1) if a.size() > 1 else PackedStringArray(V.keys())):
		cam.look_at_from_position(V[n][0], V[n][1]); cam.fov = V[n][2]
		for i in 8: await get_tree().process_frame
		RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("draws %d prims %dk" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]); M.free(); get_tree().quit()
