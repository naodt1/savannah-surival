extends SceneTree
## godot --headless --path . --script res://build_tools/logo_png.gd
func _init() -> void:
	for q in [["logo", 2.0], ["logo_on_dark", 2.0], ["logo_wide", 2.0], ["emblem", 2.0], ["words", 1.4], ["icon", 1.0]]:
		var i := Image.new(); var p := ProjectSettings.globalize_path("res://logo/"); print(q[0], " ", i.load_svg_from_string(FileAccess.get_file_as_string(p + q[0] + ".svg"), q[1])); i.save_png(p + q[0] + ".png")
	quit()
