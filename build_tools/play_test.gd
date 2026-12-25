extends Node
## Plays from the real start with key presses: title, opening, saving, leaving, going back to the save.
static var round_two := false
var M: Node3D
var out := ProjectSettings.globalize_path("res://build_tools/out/")
func key(k: Key, held := 0.05) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await get_tree().create_timer(held, true, false, true).timeout
func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
func pic(n: String) -> void: await get_tree().process_frame; get_viewport().get_texture().get_image().save_png(out + n + ".png")
func press(t: String) -> void:
	for b in M.screens._root.find_children("*", "Button", true, false): if (b as Button).text.begins_with(t) and not b.is_queued_for_deletion(): b.pressed.emit(); return
	print("  !! no button ", t)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; M = get_parent(); Save.DIR = "user://test_saves"; await wait(1.0); var U: Screens = M.screens; print("page: ", U.page, " at ", Time.get_ticks_msec() / 1000.0, " s")
	if not round_two:
		press("New game"); await wait(1.0); await pic("p_create"); print("page: ", U.page); press("Heavy"); press("Lioness"); await wait(0.5); await pic("p_create2"); press("Begin"); await wait(2.0); print("page: ", U.page); await key(KEY_SPACE); await wait(0.5); print("after skip: '", U.page, "' hud ", M.hud.visible, " auto ", M.lion.auto)
		var p: Vector3 = M.lion.position; await key(KEY_W, 2.0); print("walked %.1f m" % p.distance_to(M.lion.position))
		await key(KEY_V); await wait(0.1); print("night eyes off: ", not M.day.night_eyes); await key(KEY_V)
		for k in [KEY_M, KEY_J, KEY_H]: await key(k); await wait(0.2); var a: String = U.page; await key(k); await wait(0.2); print("  opened ", a, ", closed to '", U.page, "' paused ", get_tree().paused)
		await key(KEY_F5); await wait(0.3); print("quick save: ", FileAccess.file_exists(Save.path("1")), " note '", M.hud._note.text, "'"); print("saved at ", M.lion.position.snapped(Vector3.ONE * 0.1), " hour %.2f" % M.day.hour)
		await key(KEY_ESCAPE); await wait(0.3); print("page: ", U.page); await pic("p_pause"); press("Settings"); await wait(0.3); print("page: ", U.page); await pic("p_settings"); press("Picture"); await wait(0.3); press("Fast"); await wait(0.5); await pic("p_settings2"); print("look ", Options.look()); press("Balanced"); await key(KEY_ESCAPE); await wait(0.3); print("Esc from settings: ", U.page); round_two = true; press("Quit to menu"); return
	await pic("p_title"); press("Settings"); await wait(0.4); await pic("p_settings3"); print("page: ", U.page); press("Back"); await wait(0.3); print("back to ", U.page); print("newest ", Save.newest()); press("Load game"); await wait(0.4); await pic("p_saves"); press("Load"); await wait(0.5)
	print("back: '", U.page, "' at ", M.lion.position.snapped(Vector3.ONE * 0.1), " hour %.2f auto " % M.day.hour, M.lion.auto, " paused ", get_tree().paused); var p: Vector3 = M.lion.position; await key(KEY_W, 1.5); print("walked %.1f m" % p.distance_to(M.lion.position)); await pic("p_play")
	M.life.health = 0.0; await wait(0.6); print("death page: ", U.page); await pic("p_end"); for s in Save.SLOTS: for x in [".json", ".jpg"]: DirAccess.remove_absolute(Save.path(s).trim_suffix(".json") + x)
	DirAccess.remove_absolute(Save.DIR); DirAccess.remove_absolute(Options.FILE); print("PLAY DONE"); get_tree().quit()
