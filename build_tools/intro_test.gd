extends Node
## Pictures of the start, every quarter of a second. godot --audio-driver Dummy --path . -- --intro [skip] [clipskip] [mash]
func _ready() -> void:
	get_window().set_flag(Window.FLAG_NO_FOCUS, true); var tag := "s" if "clipskip" in OS.get_cmdline_user_args() else "n"
	process_mode = Node.PROCESS_MODE_ALWAYS; var U: Screens = get_parent().screens; var out := ProjectSettings.globalize_path("res://build_tools/out/"); var i: Intro = null; var worst := 0.0; var next := 0.0; var n := 0; var began := Time.get_ticks_msec(); var last := began; var was := ""; var skipped := false; var over := 0
	await get_tree().process_frame
	for c in get_parent().get_children(): if c is Intro: i = c; i.deaf = true; i._still = false
	while over < 60:
		await get_tree().process_frame; var now := Time.get_ticks_msec()
		if not is_instance_valid(i) or i.stage == "fade": over += 1
		if is_instance_valid(i) and i.stage == "card" and was == "clip": await RenderingServer.frame_post_draw; var im0 := get_viewport().get_texture().get_image(); print("      first picture after the film, brightest corner %.3f" % maxf(im0.get_pixel(im0.get_width() - 5, im0.get_height() - 5).v, im0.get_pixel(5, 5).v))
		if is_instance_valid(i):
			if i.stage != was: print("%5.2f s  %s, longest frame before it %d ms" % [(now - began) / 1000.0, i.stage, worst]); was = i.stage; worst = 0.0
			worst = maxf(worst, now - last)
			if "clipskip" in OS.get_cmdline_user_args() and i.stage == "clip" and i.t > 1.5 and not skipped: skipped = true; i.deaf = false; var k := InputEventKey.new(); k.keycode = KEY_SPACE; k.pressed = true; Input.parse_input_event(k); await get_tree().process_frame; i.deaf = true; print("      key pressed: now ", i.stage)
			if "mash" in OS.get_cmdline_user_args() and i.stage in ["card", "wait", "leave"] and n % 3 == 0: i.deaf = false; var k := InputEventKey.new(); k.keycode = KEY_SPACE; k.pressed = true; Input.parse_input_event(k); await get_tree().process_frame; i.deaf = true
			if "skip" in OS.get_cmdline_user_args() and i.stage == "logo" and i.t > 1.6 and not skipped: skipped = true; i.deaf = false; var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.pressed = true; Input.parse_input_event(e)
		last = now
		if (now - began) / 1000.0 >= next: next += 0.25; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(800, 450); im.save_jpg(out + "h_in%s%03d.jpg" % [tag, n]); n += 1; last = Time.get_ticks_msec()
	await get_tree().create_timer(0.5, true).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out + "h_in_end.png"); print("page ", U.page, " paused ", get_tree().paused, " focus ", get_viewport().gui_get_focus_owner(), " pictures ", n); get_tree().quit()
