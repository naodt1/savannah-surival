extends Node
## Looks at the tourists: -- --hunt people [close]. Silent. Pictures go to build_tools/out/people_*.png
var M
func _ready() -> void:
	M = get_parent(); M.day.hour = 9.0; M.day.apply(); M.lion.auto = {x = 0.0}; M.hud.visible = false; var o := Vector2(20, 60); var c := Camera3D.new(); add_child(c); c.make_current(); var all := []
	var acts := ["stand", "photo", "binoculars", "phone", "talk", "walk", "run", "ride", "photo"]; var things := ["camera", "camera", "binoculars", "phone", "", "camera", "", "", "phone"]
	for i in 9:
		var t := Tourist.make("guide" if i == 4 else "tourist", i); add_child(t); t.position = Vector3(o.x + i * 1.25, M.world.ground(o.x + i * 1.25, o.y), o.y); t.act(acts[i]); t.hold(things[i]); t.pace = 1.3 if acts[i] == "walk" else 3.0; all.append(t)
	var mid := Vector3(o.x + 5.0, M.world.ground(o.x + 5.0, o.y) + 1.0, o.y); var shots := {row = [mid + Vector3(0, 0.9, -7.5), mid, 46.0], a = [mid + Vector3(-3.1, 0.6, -2.6), mid + Vector3(-3.1, 0.4, 0), 55.0], b = [mid + Vector3(0.6, 0.6, -2.6), mid + Vector3(0.6, 0.2, 0), 55.0], c = [mid + Vector3(4.2, 0.6, -2.6), mid + Vector3(4.2, 0.1, 0), 55.0], side = [mid + Vector3(-5.6, 0.7, -1.2), mid + Vector3(-3.4, 0.45, 0.1), 50.0], face = [all[1].position + Vector3(0.45, 1.66, -0.95), all[1].position + Vector3(0, 1.5, 0), 45.0]}
	for i in 150: await get_tree().process_frame
	for k in shots:
		c.global_position = shots[k][0]; c.look_at(shots[k][1]); c.fov = shots[k][2]; for t in all: t.look_at_point(c.global_position + Vector3(3.0, 0, 0) if k == "row" else c.global_position)
		for i in 50: await get_tree().process_frame
		RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build_tools/out/people_%s.png" % k))
	print("PEOPLE done"); get_tree().quit()
